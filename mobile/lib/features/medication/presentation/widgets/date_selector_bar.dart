import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class DateSelectorBar extends StatelessWidget {
  static const int daysBeforeToday = 15;
  static const int totalDays = 31;
  static const int todayIndex = daysBeforeToday;
  static const double itemWidth = 60.0;
  static const double itemHorizontalMargin = 4.0;
  static const double itemExtent = itemWidth + itemHorizontalMargin * 2;

  static int? indexForDate(DateTime date) {
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    final index = todayIndex + targetUtc.difference(todayUtc).inDays;
    if (index < 0 || index >= totalDays) return null;
    return index;
  }

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final ScrollController? scrollController;

  const DateSelectorBar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.scrollController,
  });

  String _getTurkishDayName(int weekday) {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days[weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dates = List.generate(
      totalDays,
      (index) => today.subtract(Duration(days: daysBeforeToday - index)),
    );

    return SizedBox(
      height: 80,
      child: ListView.builder(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final primaryColor = colorScheme.primary;
          final isSelected =
              date.year == selectedDate.year &&
              date.month == selectedDate.month &&
              date.day == selectedDate.day;
          final isToday = index == todayIndex;

          final Color backgroundColor;
          final Color borderColor;
          final double borderWidth;
          final Color dayNameColor;
          final Color dayNumberColor;

          if (isSelected) {
            backgroundColor = primaryColor;
            borderColor = primaryColor;
            borderWidth = 1.0;
            dayNameColor = colorScheme.onPrimary;
            dayNumberColor = colorScheme.onPrimary;
          } else if (isToday) {
            backgroundColor = primaryColor.withValues(alpha: 0.14);
            borderColor = primaryColor.withValues(alpha: 0.55);
            borderWidth = 1.5;
            dayNameColor = primaryColor.withValues(alpha: 0.9);
            dayNumberColor = primaryColor;
          } else {
            backgroundColor = colorScheme.surface;
            borderColor = colorScheme.outlineVariant;
            borderWidth = 1.0;
            dayNameColor = colorScheme.onSurfaceVariant;
            dayNumberColor = colorScheme.onSurface;
          }

          return GestureDetector(
            onTap: () => onDateSelected(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: itemWidth,
              margin: const EdgeInsets.symmetric(
                horizontal: itemHorizontalMargin,
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: AppRadius.lg,
                border: Border.all(
                  color: borderColor,
                  width: borderWidth,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _getTurkishDayName(date.weekday),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dayNameColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${date.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: dayNumberColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (isToday && !isSelected) ...[
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
