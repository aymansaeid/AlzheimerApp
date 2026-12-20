import 'package:material_ui/material_ui.dart';

import '../widgets/date_selector_bar.dart';

/// Manages [DateSelectorBar] scroll positioning, today visibility tracking,
/// and centering animations for [MedicineListScreen].
class DateBarScrollController extends ChangeNotifier {
  final ScrollController scrollController = ScrollController();

  bool _isCenteringToday = false;
  bool _isTodayOffScreen = false;
  bool _isDisposed = false;

  bool get isCenteringToday => _isCenteringToday;
  bool get isTodayOffScreen => _isTodayOffScreen;

  void init() {
    scrollController.addListener(_onDateBarScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed) return;
      scrollToToday(animate: false);
      _onDateBarScroll();
    });
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static bool isToday(DateTime date) {
    return isSameDay(date, DateTime.now());
  }

  void _onDateBarScroll() {
    if (_isDisposed || !scrollController.hasClients) return;
    final position = scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return;
    }

    const todayStart =
        DateSelectorBar.todayIndex * DateSelectorBar.itemExtent +
        DateSelectorBar.itemHorizontalMargin;
    const todayEnd = todayStart + DateSelectorBar.itemWidth;

    final visibleStart = position.pixels;
    final visibleEnd = position.pixels + position.viewportDimension;
    final isOffScreen = todayEnd <= visibleStart || todayStart >= visibleEnd;

    if (isOffScreen != _isTodayOffScreen) {
      _isTodayOffScreen = isOffScreen;
      notifyListeners();
    }
  }

  double? _computeTargetOffsetForDate(DateTime date) {
    if (_isDisposed || !scrollController.hasClients) return null;
    final position = scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return null;
    }

    final index = DateSelectorBar.indexForDate(date);
    if (index == null) return null;

    final itemCenter =
        index * DateSelectorBar.itemExtent + DateSelectorBar.itemExtent / 2;
    return (itemCenter - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  bool _needsScrollToToday() {
    final targetOffset = _computeTargetOffsetForDate(DateTime.now());
    if (targetOffset == null) return false;
    return (scrollController.position.pixels - targetOffset).abs() >= 1.0;
  }

  Future<void> scrollToDate(DateTime date, {bool animate = true}) async {
    final targetOffset = _computeTargetOffsetForDate(date);
    if (targetOffset == null) return;

    if (animate) {
      await scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      scrollController.jumpTo(targetOffset);
    }
  }

  Future<void> scrollToToday({bool animate = true}) {
    return scrollToDate(DateTime.now(), animate: animate);
  }

  void centerTodayAndRevealList() {
    if (!_needsScrollToToday()) return;
    _isCenteringToday = true;
    notifyListeners();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_isDisposed) return;
      await scrollToToday(animate: true);
      if (!_isDisposed) {
        _isCenteringToday = false;
        notifyListeners();
      }
    });
  }

  void clearCentering() {
    if (_isCenteringToday) {
      _isCenteringToday = false;
      notifyListeners();
    }
  }

  void goToToday({
    required DateTime selectedDate,
    required void Function(DateTime date) onSelectToday,
  }) {
    if (!isToday(selectedDate)) {
      final today = DateTime.now();
      onSelectToday(today);
      if (!_isCenteringToday) {
        centerTodayAndRevealList();
      }
    } else {
      // Today is already selected; only re-center the date bar without a backend request
      scrollToToday(animate: true);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    scrollController.removeListener(_onDateBarScroll);
    scrollController.dispose();
    super.dispose();
  }
}
