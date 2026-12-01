import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/medication/presentation/widgets/dosage_selector.dart';

void main() {
  group('DosageSelector.parse', () {
    test('parses standard amount and known unit', () {
      final result = DosageSelector.parse('10 mg');
      expect(result.amount, '10');
      expect(result.unit, 'mg');
      expect(result.isCustomUnit, isFalse);
    });

    test('parses amount and unit without space and case-insensitively', () {
      final result = DosageSelector.parse('0,5 hap');
      expect(result.amount, '0.5');
      expect(result.unit, 'Hap');
      expect(result.isCustomUnit, isFalse);
    });

    test('parses unknown unit as custom unit', () {
      final result = DosageSelector.parse('2 Ampul');
      expect(result.amount, '2');
      expect(result.unit, 'Ampul');
      expect(result.isCustomUnit, isTrue);
    });

    test('handles empty string with defaults', () {
      final result = DosageSelector.parse('');
      expect(result.amount, '');
      expect(result.unit, DosageSelector.defaultUnit);
      expect(result.isCustomUnit, isFalse);
    });

    test('handles non-numeric legacy dosage as custom unit', () {
      final result = DosageSelector.parse('Günde bir kez');
      expect(result.amount, '');
      expect(result.unit, 'Günde bir kez');
      expect(result.isCustomUnit, isTrue);
    });
  });

  group('DosageSelector.format', () {
    test('formats amount and unit with normalized decimal', () {
      expect(DosageSelector.format(amount: '0,5', unit: 'Hap'), '0.5 Hap');
      expect(DosageSelector.format(amount: ' 10 ', unit: ' mg '), '10 mg');
    });
  });

  group('DosageSelector widget', () {
    testWidgets('updates amount via quick chip and unit via bottom sheet', (
      tester,
    ) async {
      final amountController = TextEditingController();
      final customUnitController = TextEditingController();
      String selectedUnit = DosageSelector.defaultUnit;
      bool isCustomUnit = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return DosageSelector(
                  amountController: amountController,
                  customUnitController: customUnitController,
                  selectedUnit: selectedUnit,
                  isCustomUnit: isCustomUnit,
                  onUnitChanged: (unit) {
                    setState(() => selectedUnit = unit);
                  },
                  onCustomUnitModeChanged: (custom) {
                    setState(() => isCustomUnit = custom);
                  },
                );
              },
            ),
          ),
        ),
      );

      // Tap quick amount chip '0.5'
      await tester.tap(find.text('0.5'));
      await tester.pumpAndSettle();
      expect(amountController.text, '0.5');

      // Open unit picker bottom sheet and select 'mg'
      await tester.tap(find.text('Hap'));
      await tester.pumpAndSettle();
      expect(find.text('Ölçü Birimi Seçin'), findsOneWidget);

      await tester.tap(find.text('mg'));
      await tester.pumpAndSettle();
      expect(selectedUnit, 'mg');
      expect(isCustomUnit, isFalse);

      amountController.dispose();
      customUnitController.dispose();
    });
  });
}
