import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/medication/presentation/widgets/date_selector_bar.dart';

void main() {
  testWidgets(
    'DateSelectorBar uses high-contrast primary/onPrimary colors in darkTheme',
    (tester) async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));
      final darkTheme = AppTheme.darkTheme;
      final scrollController = ScrollController(
        initialScrollOffset:
            (DateSelectorBar.todayIndex - 2) * DateSelectorBar.itemExtent,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: DateSelectorBar(
              selectedDate: yesterday,
              onDateSelected: (_) {},
              scrollController: scrollController,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final selectedDayText = tester.widget<Text>(
        find.text('${yesterday.day}').first,
      );
      expect(selectedDayText.style?.color, darkTheme.colorScheme.onPrimary);

      final todayText = tester.widget<Text>(find.text('${today.day}').first);
      expect(todayText.style?.color, darkTheme.colorScheme.primary);
      expect(todayText.style?.color, isNot(darkTheme.colorScheme.surface));

      scrollController.dispose();
    },
  );
}
