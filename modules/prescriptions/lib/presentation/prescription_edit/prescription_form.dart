import 'package:ui_kit/ui_kit.dart';
import 'package:collection/collection.dart';
import 'package:localization/localization.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prescriptions/domain/domain.dart';
import 'package:prescriptions/presentation/prescription_edit/prescription_edit.dart';
import 'package:prescriptions/util/util.dart';

const _maxCommentLength = 1024;

/// Виджет ввода данных назначения
class PrescriptionForm extends StatelessWidget {
  const PrescriptionForm({required this.commentContoroller, super.key});

  /// Контроллер поля комментария (владелец — State экрана).
  final TextEditingController commentContoroller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PrescriptionEditCubit>();
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: BlocSelector<PrescriptionEditCubit, PrescriptionEditState, PrescriptionType?>(
        selector: (state) => state.type,
        builder: (_, type) {
          return Column(
            children: [
              if (type == PrescriptionType.courseOfTreatment) _buildPeriodSelector(cubit),
              BlocSelector<PrescriptionEditCubit, PrescriptionEditState, TreatmentPeriod>(
                selector: (state) => state.treatmentPeriod,
                builder: (_, periodData) => _periodForm(context, cubit, periodData),
              ),
              type.hasDrugs ? _buildDrugList(context, cubit) : const SizedBox(),
              FormEditCard([
                EditCardData(
                  controller: commentContoroller,
                  label: LocaleKeys.prescriptionComment.tr(),
                  maxLength: _maxCommentLength,
                ),
              ]),
              const SizedBox(height: 64.0),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDrugList(BuildContext context, PrescriptionEditCubit cubit) {
    return BlocSelector<PrescriptionEditCubit, PrescriptionEditState, List<PrescriptionDrug>>(
      selector: (state) => state.drugs,
      builder: (context, drugList) {
        return Form(
          key: cubit.drugFormKey,
          child: FormEditCard([
            ...drugList.mapIndexed<EditCardData>(
              (index, drug) => EditCardData(
                initValue: '${drug.drugName}, ${drug.formOfDrug}, ${drug.drugDosage}',
                suffix: Icon(Icons.remove_circle_outline_rounded, color: Theme.of(context).colorScheme.error),
                onPressed: () => cubit.removeDrug(index),
              ),
            ),
            EditCardData(
              label: '${LocaleKeys.prescriptionDrug.tr()}${drugList.isNotEmpty ? '+' : '*'}',
              suffix: Icon(Icons.menu_open_rounded, color: Theme.of(context).colorScheme.primary),
              onPressed: () => _pickDrug(context, cubit),
              validator: (_) => drugList.isEmpty ? '' : null,
            ),
            // Ключ зависит от состава списка (а не UniqueKey на каждый ребилд):
            // read-only TextFormField'ы держат initialValue в своём контроллере
            // и не обновляются при переиспользовании Element — поэтому форму
            // пересобираем ровно при изменении набора препаратов, не чаще.
          ], key: ValueKey('drugs:${drugList.map((d) => '${d.drugName}/${d.drugDosage}').join(',')}')),
        );
      },
    );
  }

  Widget _periodForm(BuildContext context, PrescriptionEditCubit cubit, TreatmentPeriod? data) {
    return BlocBuilder<PrescriptionEditCubit, PrescriptionEditState>(
      buildWhen: (prev, next) =>
          prev.daysList != next.daysList || prev.atTimeList != next.atTimeList || prev.type != next.type,
      builder: (_, state) {
        final daysData = state.daysList;
        final timesData = state.atTimeList;
        return Form(
          key: cubit.dateTimeFormKey,
          child: FormEditCard([
            ...daysData.mapIndexed<EditCardData>(
              (index, date) => EditCardData(
                initValue: date.toDateShortWeekDay,
                suffix: Icon(Icons.remove_circle_outline_rounded, color: Theme.of(context).colorScheme.error),
                onPressed: () => cubit.removeDate(index),
              ),
            ),
            if (cubit.allowMultiDate || daysData.isEmpty)
              EditCardData(
                label: '${LocaleKeys.prescriptionDate.tr()}${daysData.isNotEmpty ? '+' : '*'}',
                suffix: Icon(Icons.calendar_today_outlined, color: Theme.of(context).colorScheme.primary),
                onPressed: () => _pickStartDate(context, cubit),
                validator: (_) => daysData.isEmpty ? '' : null,
              ),
            ...timesData.mapIndexed<EditCardData>(
              (index, time) => EditCardData(
                initValue: time.format(context),
                suffix: Icon(Icons.remove_circle_outline_rounded, color: Theme.of(context).colorScheme.error),
                onPressed: () => cubit.removeTime(index),
              ),
            ),
            if (cubit.allowMultiTime || timesData.isEmpty)
              EditCardData(
                label: '${LocaleKeys.prescriptionTime.tr()}${timesData.isNotEmpty ? '+' : '*'}',
                onPressed: () => _pickAtTime(context, cubit),
                validator: (_) => timesData.isEmpty ? '' : null,
                suffix: Icon(Icons.watch_later_outlined, color: Theme.of(context).colorScheme.primary),
              ),
            // Ключ по составу дат/времён — форма пересобирается при изменении
            // набора, а не на каждый ребилд (см. пояснение в _buildDrugList).
          ], key: ValueKey('period:${daysData.join(',')}|${timesData.map((t) => '${t.hour}:${t.minute}').join(',')}')),
        );
      },
    );
  }

  Future<void> _pickDrug(BuildContext context, PrescriptionEditCubit cubit) async {
    final drug = await cubit.pickDrug();
    if (drug == null || !context.mounted) return;
    final dosage = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => BsDosage(drug: drug),
    );
    if (dosage != null) cubit.addDrug(drug, dosage);
  }

  Future<void> _pickStartDate(BuildContext context, PrescriptionEditCubit cubit) async {
    final bounds = cubit.startDateBounds();
    final date = await showDatePicker(
      context: context,
      initialDate: bounds.initial,
      firstDate: bounds.first,
      lastDate: bounds.last,
    );
    if (date != null) cubit.addStartDate(date);
  }

  Future<void> _pickAtTime(BuildContext context, PrescriptionEditCubit cubit) async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time != null) cubit.addAtTime(time);
  }

  Widget _buildPeriodSelector(PrescriptionEditCubit cubit) {
    return BlocSelector<PrescriptionEditCubit, PrescriptionEditState, TreatmentPeriod>(
      selector: (state) => state.treatmentPeriod,
      builder: (_, period) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl(
              groupValue: period,
              children: <TreatmentPeriod, Widget>{
                TreatmentPeriod.daily: Text(LocaleKeys.prescriptionDaily.tr()),
                TreatmentPeriod.weekly: Text(LocaleKeys.prescriptionWeekly.tr()),
              },
              onValueChanged: cubit.onTreatmentPeriodChanged,
            ),
          ),
        );
      },
    );
  }
}
