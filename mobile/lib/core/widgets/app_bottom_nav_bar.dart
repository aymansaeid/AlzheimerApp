import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/app_bottom_nav_bar_item.dart';

import '../theme/app_theme.dart';

class AppNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const AppNavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final List<AppNavItem> items;
  final ValueChanged<int> onTap;
  final bool isEnabled;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCompact = items.length > 5;

    return IgnorePointer(
      ignoring: !isEnabled,
      child: AnimatedOpacity(
        opacity: isEnabled ? 1.0 : 0.55,
        duration: const Duration(milliseconds: 150),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == currentIndex;
                  return Expanded(
                    child: NavBarItem(
                      item: item,
                      isSelected: isSelected,
                      isCompact: isCompact,
                      onTap: isEnabled
                          ? () {
                              if (!isSelected) {
                                HapticFeedback.selectionClick();
                              }
                              onTap(index);
                            }
                          : null,
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
