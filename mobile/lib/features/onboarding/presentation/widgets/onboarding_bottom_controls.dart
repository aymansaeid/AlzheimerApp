import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class OnboardingBottomControls extends StatelessWidget {
  final int totalPages;
  final int currentPage;
  final bool isLastPage;
  final bool isCompleting;
  final VoidCallback onNext;

  const OnboardingBottomControls({
    super.key,
    required this.totalPages,
    required this.currentPage,
    required this.isLastPage,
    required this.isCompleting,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.md,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalPages, (index) {
              final isActive = index == currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                width: isActive ? 28 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isActive
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  borderRadius: AppRadius.full,
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.xxl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isCompleting ? null : onNext,
              child: isCompleting
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Text(isLastPage ? 'Başla' : 'İleri'),
            ),
          ),
        ],
      ),
    );
  }
}
