import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../domain/entities/loved_one.dart';

class LovedOnesGrid extends StatelessWidget {
  final List<LovedOne> lovedOnes;
  final BoxConstraints constraints;
  final ValueChanged<LovedOne> onMemoryPersonTapped;
  final ValueChanged<LovedOne>? onCallLovedOne;

  const LovedOnesGrid({
    super.key,
    required this.lovedOnes,
    required this.constraints,
    required this.onMemoryPersonTapped,
    this.onCallLovedOne,
  });

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;
    final int crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
    final cardWidth =
        (constraints.maxWidth - (crossAxisCount - 1) * AppSpacing.md) /
        crossAxisCount;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.86,
      ),
      itemCount: lovedOnes.length,
      itemBuilder: (context, i) {
        final p = lovedOnes[i];
        final trimmedUrl = p.profilePhotoUrl?.trim();
        final hasPhoto = trimmedUrl != null && trimmedUrl.isNotEmpty;
        final canCall =
            onCallLovedOne != null && PhoneLauncher.hasCallablePhone(p.phone);

        final fallback = Container(
          width: double.infinity,
          height: double.infinity,
          color: _getColor(theme, i),
          child: Center(
            child: AvatarCircle(
              initials: _getInitials(p.fullName),
              size: 64,
              backgroundColor: colorScheme.primary.withValues(alpha: 0.2),
              textStyle: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ),
        );

        return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: AppCardStyles.surfaceShape(context),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onMemoryPersonTapped(p),
            borderRadius: AppRadius.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      hasPhoto
                          ? AppCachedImage(
                              imageUrl: trimmedUrl,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              cacheWidthHint: cardWidth * 1.5,
                              alignment: const Alignment(0, -0.2),
                              placeholderBuilder: (_) => fallback,
                              errorBuilder: (_) => fallback,
                            )
                          : fallback,
                      if (canCall)
                        Positioned(
                          top: AppSpacing.sm,
                          right: AppSpacing.sm,
                          child: Semantics(
                            button: true,
                            label: '${p.fullName} ara',
                            child: SizedBox(
                              width: AppSizes.quickCallButton,
                              height: AppSizes.quickCallButton,
                              child: Material(
                                color: appColors.success,
                                shape: const CircleBorder(),
                                elevation: 2,
                                shadowColor: appColors.softShadow,
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => onCallLovedOne!(p),
                                  child: Icon(
                                    Icons.phone_rounded,
                                    color: appColors.onSuccess,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle(context),
                      ),
                      if (p.relationshipType.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withValues(
                              alpha: 0.65,
                            ),
                            borderRadius: AppRadius.full,
                          ),
                          child: Text(
                            p.relationshipType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.badgeLabel(
                              context,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getColor(ThemeData theme, int index) {
    final colors = theme.appColors.avatarCardTints;
    return colors[index % colors.length];
  }
}
