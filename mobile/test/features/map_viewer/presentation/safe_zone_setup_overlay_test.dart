import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/map_viewer/presentation/widgets/safe_zone_setup_overlay.dart';

void main() {
  testWidgets(
    'existing safe-zone shows icon-only delete button matching cancel/confirm height',
    (tester) async {
      var removed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SafeZoneSetupOverlay(
              patientName: 'Hasta 1',
              currentRadiusInMeters: 300,
              hasExistingSafeZone: true,
              onSave: (_) {},
              onCancel: () {},
              onRemove: () => removed = true,
            ),
          ),
        ),
      );

      expect(find.text('Sil'), findsNothing);
      final deleteIcon = find.byIcon(Icons.delete_outline_rounded);
      expect(deleteIcon, findsOneWidget);

      final deleteButton = find.ancestor(
        of: deleteIcon,
        matching: find.byType(OutlinedButton),
      );
      final cancelButton = find.ancestor(
        of: find.text('İptal'),
        matching: find.byType(OutlinedButton),
      );
      final confirmButton = find.ancestor(
        of: find.text('Onayla'),
        matching: find.byType(ElevatedButton),
      );

      final deleteSize = tester.getSize(deleteButton);
      final cancelSize = tester.getSize(cancelButton);
      final confirmSize = tester.getSize(confirmButton);

      expect(deleteSize.height, AppSizes.buttonHeight);
      expect(deleteSize.width, AppSizes.buttonHeight);
      expect(deleteSize.height, cancelSize.height);
      expect(deleteSize.height, confirmSize.height);

      await tester.tap(deleteButton);
      await tester.pump();
      expect(removed, isTrue);
    },
  );
}
