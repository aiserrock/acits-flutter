import 'package:ui_kit/ui_kit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:localization/localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:prescriptions/domain/domain.dart';

/// BS выбора дозировки лекарства
class BsDosage extends StatefulWidget {
  const BsDosage({super.key, required this.drug});

  final Drug drug;

  @override
  State<BsDosage> createState() => _BsDosageState();
}

class _BsDosageState extends State<BsDosage> {
  /// Контроллер ввода дозировки. Владеет и утилизирует его сам State.
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drug = widget.drug;
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.0),
          color: Theme.of(context).colorScheme.surfaceContainerLow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const SizedBox(height: 8.0),
              Text('${drug.name}, ${drug.formOfDrugName}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16.0),
              TextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(labelText: '${LocaleKeys.prescriptionDosage.tr()}*'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onEditingComplete: () => _onSubmit(context),
              ),
              const SizedBox(height: 24.0),
              PrimaryButton(text: LocaleKeys.commonAccept.tr(), onPressed: () => _onSubmit(context)),
            ],
          ),
        ),
      ),
    );
  }

  /// Парсит введённую дозировку и возвращает её через [Navigator.pop].
  void _onSubmit(BuildContext context) {
    final parsed = double.tryParse(_controller.text);
    if (parsed == null) return;
    Navigator.of(context).pop(parsed);
  }
}
