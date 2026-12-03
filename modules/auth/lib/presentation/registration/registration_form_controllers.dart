import 'package:core/domain.dart' show Shelter;
import 'package:material_ui/material_ui.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import 'package:auth/domain/domain.dart';
import 'package:auth/presentation/registration/registration.dart';

/// Держатель UI-контроллеров экрана регистрации.
///
/// Живёт в [State] экрана и передаётся детям через [RegistrationScope].
/// Все [TextEditingController] и [TabController] диспозятся в
/// [disposeControllers], который вызывается из [State.dispose].
class RegistrationFormControllers {
  RegistrationFormControllers({required this.tabController});

  final TabController tabController;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  final orgUserForm = GlobalKey<FormState>();
  final orgForm = GlobalKey<FormState>();

  final customerForm = GlobalKey<FormState>();
  final customerRoleForm = GlobalKey<FormState>();

  /// Логин
  final orgLoginController = TextEditingController();

  /// Пароль
  final orgPassController = TextEditingController();

  /// Почта
  final orgEmailController = TextEditingController();

  /// Телефон
  final orgPhoneController = TextEditingController();
  final phoneFormatter = MaskTextInputFormatter(
    mask: '+# (###) ###-##-##',
    filter: {"#": RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );

  /// Фамилия
  final orgSNameController = TextEditingController();

  /// Имя
  final orgNameController = TextEditingController();

  /// Отчество
  final orgMNameController = TextEditingController();

  /// Название приюта
  final orgShelterNameController = TextEditingController();

  /// Страна
  final orgCountryNameController = TextEditingController();

  /// Область
  final orgRegionNameController = TextEditingController();

  /// Город
  final orgCityNameController = TextEditingController();

  /// Пароль
  final customerPassController = TextEditingController();

  /// Почта
  final customerEmailController = TextEditingController();

  /// Фамилия
  final customerSNameController = TextEditingController();

  /// Имя
  final customerNameController = TextEditingController();

  /// Диспозит все [TextEditingController]. Вызывается из [State.dispose].
  void disposeControllers() {
    orgLoginController.dispose();
    orgPassController.dispose();
    orgEmailController.dispose();
    orgPhoneController.dispose();
    orgSNameController.dispose();
    orgNameController.dispose();
    orgMNameController.dispose();
    orgShelterNameController.dispose();
    orgCountryNameController.dispose();
    orgRegionNameController.dispose();
    orgCityNameController.dispose();
    customerPassController.dispose();
    customerEmailController.dispose();
    customerSNameController.dispose();
    customerNameController.dispose();
  }

  /// Собрать ввод администратора из введённых данных.
  AdminRegistrationInput buildAdmin() {
    return AdminRegistrationInput(
      email: orgEmailController.text,
      password: orgPassController.text,
      firstName: orgNameController.text,
      lastName: orgSNameController.text,
      fathersName: orgMNameController.text,
      phoneNumber: orgPhoneController.text,
      shelterName: orgShelterNameController.text,
      country: orgCountryNameController.text,
      city: orgCityNameController.text,
      region: orgRegionNameController.text,
    );
  }

  /// Собрать ввод кастомера из введённых данных.
  WorkerRegistrationInput buildCustomer({required Shelter? shelter, required CustomerRole role}) {
    return WorkerRegistrationInput(
      shelterId: shelter?.id,
      email: customerEmailController.text,
      password: customerPassController.text,
      firstName: customerNameController.text,
      lastName: customerSNameController.text,
      role: role == CustomerRole.employer ? WorkerRole.worker : WorkerRole.guest,
    );
  }
}
