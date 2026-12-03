import 'dart:async';
import 'package:ui_kit/ui_kit.dart';
import 'package:localization/localization.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:auth/presentation/registration/registration.dart';
import 'package:auth/util/util.dart';

/// Форма ввода данных при регистрации кастомера
class RegistrationCustomerForm extends StatelessWidget {
  const RegistrationCustomerForm({super.key});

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
            child: Padding(padding: const EdgeInsets.all(16.0), child: _buildCustomerForm(context)),
          ),
          const SizedBox(height: 24.0),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(LocaleKeys.regAboutOrg.tr(), style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 16.0),
          _buildCustomerRoleForm(context),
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

  Widget _buildCustomerForm(BuildContext context) {
    final forms = RegistrationScope.of(context);
    return Form(
      key: forms.customerForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: forms.customerEmailController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorEmail.tr()} *',
              hintText: 'example@mail.ru',
            ),
            validator: Validator.emailValidator,
            keyboardType: TextInputType.emailAddress,
          ),
          TextFormField(
            controller: forms.customerPassController,
            decoration: InputDecoration(labelText: '${LocaleKeys.loginPassLabel.tr()} *'),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.customerSNameController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorLastName.tr()} *',
              hintText: LocaleKeys.regLastNameHint.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
          TextFormField(
            controller: forms.customerNameController,
            decoration: InputDecoration(
              labelText: '${LocaleKeys.animalCuratorName.tr()} *',
              hintText: LocaleKeys.regFirstNameHint.tr(),
            ),
            validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerRoleForm(BuildContext context) {
    final forms = RegistrationScope.of(context);
    return Form(
      key: forms.customerRoleForm,
      child: Builder(
        builder: (context) {
          return BlocBuilder<RegistrationCubit, RegistrationState>(
            builder: (_, state) {
              return FormEditCard(
                [
                  EditCardData(
                    label: LocaleKeys.regUserRole.tr(),
                    content: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl(
                          groupValue: state.role,
                          children: <CustomerRole, Widget>{
                            CustomerRole.employer: Text(CustomerRole.employer.value),
                            CustomerRole.guest: Text(CustomerRole.guest.value),
                          },
                          onValueChanged: context.read<RegistrationCubit>().onCustomerRoleChanged,
                          backgroundColor: context.appColors.indicatorActive,
                        ),
                      ),
                    ),
                  ),
                  EditCardData(
                    label: LocaleKeys.shelterSelectShelter.tr(),
                    initValue: state.shelter?.name,
                    suffix: Icon(Icons.menu_open_rounded, color: Theme.of(context).colorScheme.primary),
                    onPressed: () => _pickShelter(context),
                    validator: Validator.emptyValidatorMsg(LocaleKeys.regFieldEmptyError.tr()),
                  ),
                ],
                key: UniqueKey(),
                padding: const EdgeInsets.only(),
                margin: const EdgeInsets.all(16.0),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _pickShelter(BuildContext context) async {
    final cubit = context.read<RegistrationCubit>();
    final router = RegistrationScope.routerOf(context);
    final shelter = await router.pickShelterFromSearch();
    if (shelter != null) cubit.setShelter(shelter);
  }
}

extension CustomerRoleX on CustomerRole {
  String get value => this == CustomerRole.employer ? LocaleKeys.regEmployee.tr() : LocaleKeys.regGuest.tr();
}
