import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/notifications/domain/entities/alert_entity.dart';
import 'package:mobile/features/notifications/presentation/widgets/alert_list_tile.dart';

void main() {
  final sampleAlert = AlertEntity(
    id: 'alert-1',
    patientId: 'patient-1',
    alertType: 0,
    message: 'Hasta güvenli bölge dışına çıktı',
    isRead: false,
    sentAt: DateTime.now().subtract(const Duration(minutes: 5)),
  );

  Widget buildTestableTile({
    required VoidCallback onDelete,
    VoidCallback? onTap,
    ValueNotifier<String?>? openSwipeAlertId,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: AlertListTile(
            key: ValueKey(sampleAlert.id),
            alert: sampleAlert,
            onDelete: onDelete,
            onTap: onTap,
            openSwipeAlertId: openSwipeAlertId,
          ),
        ),
      ),
    );
  }

  testWidgets('partial swipe reveals Sil button and tapping it calls onDelete', (
    tester,
  ) async {
    var deleteCount = 0;
    await tester.pumpWidget(
      buildTestableTile(onDelete: () => deleteCount++),
    );

    expect(find.text('Sil'), findsNothing);

    final tileFinder = find.byType(AlertListTile);
    await tester.drag(tileFinder, const Offset(-80, 0));
    await tester.pumpAndSettle();

    expect(find.text('Sil'), findsOneWidget);
    expect(deleteCount, 0);

    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();

    expect(deleteCount, 1);
  });

  testWidgets('full swipe deletes immediately without tapping Sil button', (
    tester,
  ) async {
    var deleteCount = 0;
    await tester.pumpWidget(
      buildTestableTile(onDelete: () => deleteCount++),
    );

    final tileWidth = tester.getSize(find.byType(AlertListTile)).width;
    await tester.drag(find.byType(AlertListTile), Offset(-tileWidth * 0.7, 0));
    await tester.pumpAndSettle();

    expect(deleteCount, 1);
  });
}
