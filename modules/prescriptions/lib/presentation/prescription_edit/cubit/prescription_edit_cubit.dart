import 'dart:async';
import 'dart:math';
import 'package:localization/localization.dart';

import 'package:util/util.dart';
import 'package:collection/collection.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';

import 'package:prescriptions/domain/domain.dart';
import 'package:prescriptions/presentation/presentation.dart';

const _shiftFirtsStartDate = Duration(days: 30);
const _shiftLastStartDate = Duration(days: 120);

/// Cubit экрана создания/редактирования назначения.
///
/// Владеет всем бизнес-состоянием ([PrescriptionEditState]) и логикой
/// (загрузка по id, сборка и отправка назначения, добавление/удаление
/// лекарств, дат и времён, выбор животного/лекарства через поиск).
/// [BuildContext] сюда не попадает: пикеры дат/времени и шторку дозировки
/// показывает `PrescriptionForm` и передаёт выбранное значение методами
/// `add*`. UI-контроллеры ([TabController], [TextEditingController]) остаются
/// во [StatefulWidget] экрана.
///
/// Зависимости инъектятся через конструктор: репозиторий назначений
/// ([Result], без DTO), порт навигации (поиск животного/препарата), порт
/// загрузки животного (мостится к `AnimalRepository`), порт имён типов и ключ
/// ScaffoldMessenger приложения.
class PrescriptionEditCubit extends Cubit<PrescriptionEditState> {
  PrescriptionEditCubit(
    this._repository,
    this._router,
    this._animalLoader,
    this._typeLabels,
    this._scaffoldMessengerKey, {
    this.editPrescriptionId,
    this.editPrescription,
    PrescriptionAnimalRef? initAnimal,
    int? initAnimalId,
  }) : super(PrescriptionEditState(animal: initAnimal, type: _filteredTypes[_initialTabIndex(editPrescription)])) {
    // Strangler-шов: карточка животного мигрирована на модуль animals. Для
    // preset-животного при создании назначения экран приходит с id —
    // подгружаем сущность через порт загрузки (не chopper).
    if (initAnimal == null && initAnimalId != null) unawaited(_loadInitAnimal(initAnimalId));
  }

  /// Типы без служебного [PrescriptionType.unknown] — в том же порядке, что и
  /// табы на экране (см. [getTypes]).
  static final List<PrescriptionType> _filteredTypes = PrescriptionType.selectable;

  /// Индекс начального типа в ОТФИЛЬТРОВАННОМ списке [_filteredTypes]
  /// (совпадает с индексом таба).
  static int _initialTabIndex(Prescription? editPrescription) {
    final type = editPrescription?.type;
    if (type == null) return 0;
    return max(_filteredTypes.indexOf(type), 0);
  }

  final int? editPrescriptionId;
  final Prescription? editPrescription;
  final PrescriptionRepository _repository;
  final PrescriptionsRouterService _router;
  final PrescriptionAnimalLoader _animalLoader;
  final PrescriptionTypeLabels _typeLabels;
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey;

  final dateTimeFormKey = GlobalKey<FormState>();
  final drugFormKey = GlobalKey<FormState>();

  /// Является ли данный экран Редактированием назначения (по дефолту - false,
  /// Создание нового).
  bool get isEdit => editPrescription != null || editPrescriptionId != null;

  /// Отправка формы: собирает [Prescription] и создаёт/обновляет назначение.
  ///
  /// Возвращает сохранённое [Prescription] при успехе, либо `null` (ошибка
  /// показана через [state]) — виджет закрывает экран с результатом.
  Future<Prescription?> submit({required String description}) async {
    if (_checkIsLoading) return null;
    Log.debug('PrescriptionEditCubit.submit isEdit=$isEdit');

    final animalId = state.animal?.id;
    if (animalId == null) {
      _showError(LocaleKeys.prescriptionPickAnimalMsg.tr());
      return null;
    }
    if (!(dateTimeFormKey.currentState?.validate() ?? false)) return null;
    if (state.type.hasDrugs && !(drugFormKey.currentState?.validate() ?? false)) return null;

    final data = Prescription(
      id: editPrescription?.id ?? editPrescriptionId,
      animal: animalId,
      type: state.type ?? PrescriptionType.unknown,
      description: description,
      drugs: state.drugs,
      duration: state.type == PrescriptionType.courseOfTreatment && state.treatmentPeriod == TreatmentPeriod.weekly
          ? PrescriptionDuration.everyWeek
          : PrescriptionDuration.custom,
      executions: [
        ...state.daysList
            .map<Iterable<PrescriptionExecution>>(
              (day) => state.atTimeList.map((time) => PrescriptionExecution(executeAt: day.mergeTime(time))),
            )
            .expand((list) => list),
      ],
    );

    safeEmit(state.copyWith(screen: const DataState.loading()));
    final result = isEdit ? await _repository.update(data) : await _repository.create(data);
    return result.fold(
      (failure) {
        Log.error('PrescriptionEditCubit.submit failed', failure);
        safeEmit(state.copyWith(screen: DataState.error(failure)));
        return null;
      },
      (prescription) {
        Log.info('PrescriptionEditCubit.submit ok: id=${prescription.id}');
        safeEmit(state.copyWith(screen: DataState.content(prescription)));
        return prescription;
      },
    );
  }

  List<PrescriptionType> getTypes() => _filteredTypes;

  List<String> getTabs() {
    return getTypes().map<String>((type) => _typeLabels.nameForWire(type.wire) ?? '').toList();
  }

  /// Можно ли установить несколько дат для данного типа назначения.
  bool get allowMultiDate => state.type.allowMultiDate;

  /// Можно ли установить время несколько время для данного типа назначения.
  bool get allowMultiTime => state.type.allowMultiTime;

  bool get _checkIsLoading {
    if (state.loading) {
      _showError(LocaleKeys.prescriptionWaitLoadingMsg.tr());
    }
    return state.loading;
  }

  /// Подгружает preset-животное по id (создание назначения из карточки).
  Future<void> _loadInitAnimal(int animalId) async {
    final ref = await _animalLoader.loadById(animalId);
    if (ref == null) {
      Log.error('PrescriptionEditCubit._loadInitAnimal failed: id=$animalId');
      return;
    }
    safeEmit(state.copyWith(animal: ref));
  }

  /// Загружает назначение (и животное) в режиме редактирования.
  ///
  /// Возвращает индекс вкладки, на которую нужно перейти (или `null`), чтобы
  /// виджет синхронизировал [TabController]; комментарий возвращается через
  /// колбэк [onComment].
  Future<int?> setEditedState({ValueChanged<String>? onComment}) async {
    Log.debug('PrescriptionEditCubit.setEditedState id=$editPrescriptionId');
    Prescription? prescription;
    final id = editPrescriptionId;
    if (editPrescription != null) {
      prescription = editPrescription;
    } else if (id != null) {
      final result = await _repository.getById(id);
      prescription = result.fold((failure) {
        Log.error('PrescriptionEditCubit.setEditedState failed', failure);
        safeEmit(state.copyWith(screen: DataState.error(failure)));
        return null;
      }, (value) => value);
    }

    if (prescription == null) return null;

    final animalId = prescription.animal;
    final ref = await _animalLoader.loadById(animalId);
    if (ref == null) {
      Log.error('PrescriptionEditCubit.setEditedState failed: animal load failed id=$animalId');
      safeEmit(state.copyWith(screen: const DataState.error(UnknownFailure())));
      return null;
    }

    var next = state.copyWith(screen: DataState.content(prescription), animal: ref);

    final drugs = prescription.drugs;
    if (drugs.isNotEmpty) {
      next = next.copyWith(drugs: drugs);
    }

    final executuons = prescription.executions;
    final days = <DateTime>{}
      ..addAll(executuons.map((item) => item.executeAt).map((date) => DateTime(date.year, date.month, date.day)));
    final times = <TimeOfDay>{}
      ..addAll(executuons.map((item) => item.executeAt).map((time) => TimeOfDay(hour: time.hour, minute: time.minute)));

    if (days.isNotEmpty && times.isNotEmpty) {
      next = next.copyWith(daysList: days.toList()..sort(), atTimeList: times.toList()..sort(TimeOfDayX.timeSort));
    }

    final comment = prescription.description;
    if (comment != null) onComment?.call(comment);

    if (prescription.duration == PrescriptionDuration.everyWeek &&
        prescription.type == PrescriptionType.courseOfTreatment) {
      next = next.copyWith(treatmentPeriod: TreatmentPeriod.weekly);
    }

    safeEmit(next);
    Log.info('PrescriptionEditCubit.setEditedState ok: id=${prescription.id}');

    final type = prescription.type;
    final tabIndex = _filteredTypes.indexOf(type);
    return tabIndex >= 0 ? tabIndex : null;
  }

  void onAnimalPressed() {
    if (isEdit) {
      _showError(LocaleKeys.prescriptionCantChangeAnimalMsg.tr());
      return;
    }
    unawaited(
      _router.pickAnimal().then((animal) {
        if (animal != null) {
          safeEmit(state.copyWith(animal: animal));
        }
      }),
    );
  }

  void onTreatmentPeriodChanged(TreatmentPeriod? period) {
    if (period == null) return;
    safeEmit(state.copyWith(treatmentPeriod: period));
  }

  /// Границы и начальная дата пикера даты приёма: следующая после последней
  /// выбранной (через день или неделю, по периодичности), иначе сегодня.
  ({DateTime initial, DateTime first, DateTime last}) startDateBounds() {
    final now = DateTime.now();
    final dateShift = state.treatmentPeriod == TreatmentPeriod.weekly ? 7 : 1;
    final initial = state.daysList.isNotEmpty ? state.daysList.max.add(Duration(days: dateShift)) : now;
    return (initial: initial, first: now.subtract(_shiftFirtsStartDate), last: now.add(_shiftLastStartDate));
  }

  /// Добавить дату приёма, выбранную в пикере.
  void addStartDate(DateTime date) {
    safeEmit(
      state.copyWith(
        daysList: List<DateTime>.from(state.daysList)
          ..add(date)
          ..sort(),
      ),
    );
  }

  void removeDate(int index) {
    safeEmit(state.copyWith(daysList: List<DateTime>.from(state.daysList)..removeAt(index)));
  }

  /// Добавить время приёма, выбранное в пикере.
  void addAtTime(TimeOfDay time) {
    safeEmit(
      state.copyWith(
        atTimeList: List<TimeOfDay>.from(state.atTimeList)
          ..add(time)
          ..sort(TimeOfDayX.timeSort),
      ),
    );
  }

  void removeTime(int index) {
    safeEmit(state.copyWith(atTimeList: List<TimeOfDay>.from(state.atTimeList)..removeAt(index)));
  }

  /// Открыть поиск препарата; `null`, если пользователь ничего не выбрал.
  Future<Drug?> pickDrug() => _router.pickDrug();

  /// Добавить препарат с дозировкой, введённой в шторке [BsDosage].
  void addDrug(Drug drug, double dosage) {
    safeEmit(
      state.copyWith(
        drugs: List<PrescriptionDrug>.from(state.drugs)
          ..add(
            PrescriptionDrug(drugId: drug.id, drugDosage: dosage, drugName: drug.name, formOfDrug: drug.formOfDrugName),
          ),
      ),
    );
  }

  void removeDrug(int index) {
    safeEmit(state.copyWith(drugs: List<PrescriptionDrug>.from(state.drugs)..removeAt(index)));
  }

  /// Обрабатывает смену вкладки: обновляет тип и обрезает лишние даты/времена
  /// для типов, не допускающих множественный выбор.
  void onTabChanged(int index) {
    final type = getTypes()[index];
    var next = state.copyWith(type: type);
    if (!type.allowMultiDate && next.daysList.length > 1) {
      next = next.copyWith(daysList: next.daysList.take(1).toList());
    }
    if (!type.allowMultiTime && next.atTimeList.length > 1) {
      next = next.copyWith(atTimeList: next.atTimeList.take(1).toList());
    }
    safeEmit(next);
  }

  void _showError(String msg) {
    _scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(height: 40.0, width: 40.0, child: LottieBuilder.asset(PrescriptionsLottieRes.crashScratch)),
              Expanded(child: Text(msg)),
            ],
          ),
        ),
      );
  }
}

enum TreatmentPeriod { daily, weekly }
