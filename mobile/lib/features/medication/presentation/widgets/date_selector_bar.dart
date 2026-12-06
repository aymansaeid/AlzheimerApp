import 'package:material_ui/material_ui.dart';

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
          final isSelected =
              date.year == selectedDate.year &&
              date.month == selectedDate.month &&
              date.day == selectedDate.day;

          return GestureDetector(
            onTap: () => onDateSelected(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: itemWidth,
              margin: const EdgeInsets.symmetric(
                horizontal: itemHorizontalMargin,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.grey.shade300,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).primaryColor.withValues(alpha: 0.3),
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
                    style: TextStyle(
                      fontSize: 14,
                      color: isSelected ? Colors.white : Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 18,
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
