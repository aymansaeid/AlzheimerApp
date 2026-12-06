import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/medication/presentation/widgets/dosage_selector.dart';

void main() {
  testWidgets('amount field and unit selector have equal height', (
    tester,
  ) async {
    final amountController = TextEditingController(text: '1');
    final customUnitController = TextEditingController();
    addTearDown(() {
      amountController.dispose();
      customUnitController.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DosageSelector(
              amountController: amountController,
              customUnitController: customUnitController,
              selectedUnit: DosageSelector.defaultUnit,
              isCustomUnit: false,
              onUnitChanged: (_) {},
              onCustomUnitModeChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    final amountSize = tester.getSize(find.byType(TextFormField).first);
    final unitSize = tester.getSize(find.byType(InputDecorator).last);

    expect(unitSize.height, equals(amountSize.height));
  });
}
