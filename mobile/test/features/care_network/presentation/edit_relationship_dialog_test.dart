import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/care_network/presentation/widgets/edit_relationship_dialog.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester, {
    String? currentRelationship,
    required ValueChanged<String> onSave,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => EditRelationshipDialog.show(
                context,
                currentRelationship: currentRelationship,
                onSave: onSave,
              ),
              child: const Text('Aç'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
  }

  testWidgets('defaults to Oğlu when current relationship is null', (
    tester,
  ) async {
    String? saved;
    await openDialog(tester, currentRelationship: null, onSave: (v) => saved = v);

    expect(find.text('Yakınlık Bilgisini Düzenle'), findsOneWidget);
    expect(find.text('Oğlu'), findsOneWidget);

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(saved, 'Oğlu');
    expect(find.text('Yakınlık Bilgisini Düzenle'), findsNothing);
  });

  testWidgets('preserves custom/unknown current relationship without crashing', (
    tester,
  ) async {
    String? saved;
    await openDialog(
      tester,
      currentRelationship: 'Komşusu',
      onSave: (v) => saved = v,
    );

    expect(find.text('Komşusu'), findsOneWidget);

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(saved, 'Komşusu');
  });

  testWidgets('selects new option and calls onSave on Kaydet', (tester) async {
    String? saved;
    await openDialog(
      tester,
      currentRelationship: 'Oğlu',
      onSave: (v) => saved = v,
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kızı').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(saved, 'Kızı');
    expect(find.text('Yakınlık Bilgisini Düzenle'), findsNothing);
  });

  testWidgets('closes dialog without calling onSave on İptal', (tester) async {
    String? saved;
    await openDialog(
      tester,
      currentRelationship: 'Oğlu',
      onSave: (v) => saved = v,
    );

    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    expect(saved, isNull);
    expect(find.text('Yakınlık Bilgisini Düzenle'), findsNothing);
  });
}
