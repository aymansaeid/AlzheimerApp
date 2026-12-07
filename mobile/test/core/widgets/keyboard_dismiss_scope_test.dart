import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/keyboard_dismiss_scope.dart';

void main() {
  Widget buildTestApp(Widget home) {
    return MaterialApp(
      builder: (context, child) => KeyboardDismissScope(child: child!),
      home: home,
    );
  }

  testWidgets('tapping empty space unfocuses active TextField', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      buildTestApp(
        Scaffold(
          body: Column(
            children: [
              TextField(focusNode: focusNode),
              const Expanded(
                child: SizedBox.expand(child: Text('Boş Alan')),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.tap(find.text('Boş Alan'));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets(
    'tapping ElevatedButton triggers onPressed and dismisses keyboard',
    (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var pressed = false;

      await tester.pumpWidget(
        buildTestApp(
          Scaffold(
            body: Column(
              children: [
                TextField(focusNode: focusNode),
                ElevatedButton(
                  onPressed: () => pressed = true,
                  child: const Text('Kaydet'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      expect(pressed, isTrue);
      expect(focusNode.hasFocus, isFalse);
    },
  );

  testWidgets('tapping another TextField transfers focus without losing it', (
    tester,
  ) async {
    final firstFocus = FocusNode();
    final secondFocus = FocusNode();
    addTearDown(() {
      firstFocus.dispose();
      secondFocus.dispose();
    });

    await tester.pumpWidget(
      buildTestApp(
        Scaffold(
          body: Column(
            children: [
              TextField(key: const Key('first'), focusNode: firstFocus),
              TextField(key: const Key('second'), focusNode: secondFocus),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('first')));
    await tester.pump();
    expect(firstFocus.hasFocus, isTrue);

    await tester.tap(find.byKey(const Key('second')));
    await tester.pump();
    expect(firstFocus.hasFocus, isFalse);
    expect(secondFocus.hasFocus, isTrue);
  });

  testWidgets('tapping outside TextField inside modal bottom sheet unfocuses it', (
    tester,
  ) async {
    final sheetFocus = FocusNode();
    addTearDown(sheetFocus.dispose);

    await tester.pumpWidget(
      buildTestApp(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Başlık'),
                        TextField(focusNode: sheetFocus),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('Aç'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(sheetFocus.hasFocus, isTrue);

    await tester.tap(find.text('Başlık'));
    await tester.pump();
    expect(sheetFocus.hasFocus, isFalse);
  });

  testWidgets('scrolling SingleChildScrollView dismisses active keyboard', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      buildTestApp(
        Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                TextField(focusNode: focusNode),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });
}
