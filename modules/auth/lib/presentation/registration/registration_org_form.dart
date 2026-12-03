import 'package:localization/localization.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:auth/presentation/registration/registration.dart';
import 'package:auth/util/util.dart';

/// Форма ввода данных при регистрации организации
class RegistrationOrgForm extends StatelessWidget {
  const RegistrationOrgForm({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 40.0),
      child: Column(
        children: [
          const SizedBox(height: 8.0),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(LocaleKeys.regAboutYou.tr(), style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 16.0),
          Card(
            child: Padding(padding: const EdgeInsets.all(16.0), child: _buildUserForm(context)),
          ),
          const SizedBox(height: 24.0),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(LocaleKeys.regAboutOrg.tr(), style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 16.0),
          Card(
            child: Padding(padding: const EdgeInsets.all(16.0), child: _buildOrgForm(context)),
          ),
          const SizedBox(height: 16.0),
          const RegistrationPersonalData(),
          const SizedBox(height: 16.0),
          const RegistrationSubmitBtn(),
          const SizedBox(height: 16.0),
          const RegistrationLoginBtn(),
          const SizedBox(height: 16.0),
          Text(LocaleKeys.loginDescribeMsg.tr(), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildUserForm(BuildContext context) {
    final forms = RegistrationScope.of(context);
    return Form(
      key: forms.orgUserForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(LocaleKeys.regAdminRegMsg.tr(), style: Theme.of(context).textTheme.bodyMedium),
          TextFormField(
            controller: forms.orgLoginController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.loginLoginLabel.tr()} *',
              hintText: LocaleKeys.regPassSymbols.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.orgPassController,
            decoration: InputDecoration(labelText: '${LocaleKeys.loginPassLabel.tr()} *'),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regLeast8Symbols.tr()),
          ),
          TextFormField(
            controller: forms.orgEmailController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorEmail.tr()} *',
              hintText: 'example@mail.ru',
            ),
            validator: Validator.emailValidator,
            keyboardType: TextInputType.emailAddress,
          ),
          TextFormField(
            controller: forms.orgPhoneController,
            decoration: InputDecoration(
              labelText: LocaleKeys.animalCuratorPhone.tr(),
              hintText: LocaleKeys.regPhoneMask.tr(),
            ),
            keyboardType: TextInputType.phone,
            inputFormatters: [forms.phoneFormatter],
          ),
          TextFormField(
            controller: forms.orgSNameController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorLastName.tr()} *',
              hintText: LocaleKeys.regLastNameHint.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.orgNameController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorName.tr()} *',
              hintText: LocaleKeys.regFirstNameHint.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.orgMNameController,
            decoration: InputDecoration(
              labelText: LocaleKeys.regFathersName.tr(),
              hintText: LocaleKeys.regMiddleNameHint.tr(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrgForm(BuildContext context) {
    final forms = RegistrationScope.of(context);
    return Form(
      key: forms.orgForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            // Was bound to the login controller: the two fields mirrored each other
            // and the organisation name was sent empty.
            controller: forms.orgShelterNameController,
            decoration: InputDecoration(labelText: LocaleKeys.regOrgName.tr()),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.orgCountryNameController,
            decoration: InputDecoration(
              labelText: LocaleKeys.regCountry.tr(),
              hintText: LocaleKeys.regWriteCountry.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.orgRegionNameController,
            decoration: InputDecoration(labelText: LocaleKeys.regRegion.tr(), hintText: LocaleKeys.regWriteRegion.tr()),
          ),
          TextFormField(
            controller: forms.orgCityNameController,
            decoration: InputDecoration(labelText: LocaleKeys.regCity.tr(), hintText: LocaleKeys.regWriteCity.tr()),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
        ],
      ),
    );
  }
}
