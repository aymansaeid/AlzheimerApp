import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/patient_entity.dart';

enum MapStatusAlertSeverity { danger, warning }

class MapStatusAlertItem {
  final MapStatusAlertSeverity severity;
  final IconData icon;
  final String message;
  final PatientEntity? targetPatient;

  const MapStatusAlertItem({
    required this.severity,
    required this.icon,
    required this.message,
    this.targetPatient,
  });
}

class MapStatusAlertBanner extends StatefulWidget {
  final List<PatientEntity> patients;
  final PatientEntity? selectedPatient;
  final ValueChanged<PatientEntity>? onAlertTap;
  final DateTime? now;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  const MapStatusAlertBanner({
    super.key,
    required this.patients,
    this.selectedPatient,
    this.onAlertTap,
    this.now,
    this.initialPage = 0,
    this.onPageChanged,
  });

  static String formatStaleDuration(DateTime lastUpdatedAt, DateTime now) {
    final diff = now.difference(lastUpdatedAt);
    if (diff.inDays >= 1) {
      return '${diff.inDays} gündür';
    }
    if (diff.inHours >= 1) {
      return '${diff.inHours} saattir';
    }
    return '1 saatten uzun süredir';
  }

  static List<MapStatusAlertItem> resolveAlerts({
    required List<PatientEntity> patients,
    PatientEntity? selectedPatient,
    DateTime? now,
  }) {
    if (selectedPatient != null) {
      return const <MapStatusAlertItem>[];
    }

    final effectiveNow = now ?? DateTime.now();
    final alerts = <MapStatusAlertItem>[];

    for (final patient in patients) {
      if (patient.isOutOfSafeZone) {
        alerts.add(
          MapStatusAlertItem(
            severity: MapStatusAlertSeverity.danger,
            icon: Icons.warning_amber_rounded,
            message: '${patient.name} güvenli bölge dışında!',
            targetPatient: patient,
          ),
        );
      }
    }

    for (final patient in patients) {
      if (patient.isLocationStale(effectiveNow)) {
        final durationText = formatStaleDuration(
          patient.lastUpdatedAt!,
          effectiveNow,
        );
        alerts.add(
          MapStatusAlertItem(
            severity: MapStatusAlertSeverity.warning,
            icon: Icons.location_disabled_rounded,
            message: '${patient.name} • $durationText konum alınamıyor',
            targetPatient: patient,
          ),
        );
      }
    }

    for (final patient in patients) {
      if (!patient.hasSafeZones) {
        alerts.add(
          MapStatusAlertItem(
            severity: MapStatusAlertSeverity.warning,
            icon: Icons.warning_amber_rounded,
            message: '${patient.name} için güvenli bölge tanımlanmamış',
            targetPatient: patient,
          ),
        );
      }
    }

    return alerts;
  }

  @override
  State<MapStatusAlertBanner> createState() => _MapStatusAlertBannerState();
}

class _MapStatusAlertBannerState extends State<MapStatusAlertBanner> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    final alerts = MapStatusAlertBanner.resolveAlerts(
      patients: widget.patients,
      selectedPatient: widget.selectedPatient,
      now: widget.now,
    );
    _currentPage =
        (widget.initialPage >= 0 && widget.initialPage < alerts.length)
        ? widget.initialPage
        : 0;
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void didUpdateWidget(covariant MapStatusAlertBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final alerts = MapStatusAlertBanner.resolveAlerts(
      patients: widget.patients,
      selectedPatient: widget.selectedPatient,
      now: widget.now,
    );
    if (alerts.isEmpty) {
      if (_currentPage != 0) {
        _currentPage = 0;
        widget.onPageChanged?.call(0);
      }
    } else if (_currentPage >= alerts.length) {
      _currentPage = 0;
      widget.onPageChanged?.call(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alerts = MapStatusAlertBanner.resolveAlerts(
      patients: widget.patients,
      selectedPatient: widget.selectedPatient,
      now: widget.now,
    );
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    final safePage = _currentPage.clamp(0, alerts.length - 1);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 46,
          child: PageView.builder(
            controller: _pageController,
            itemCount: alerts.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              widget.onPageChanged?.call(index);
            },
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: _buildCard(context, theme, appColors, alerts[index]),
            ),
          ),
        ),
        if (alerts.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(alerts.length, (index) {
                final isActive = index == safePage;
                final activeColor =
                    alerts[index].severity == MapStatusAlertSeverity.danger
                    ? appColors.danger
                    : appColors.warning;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_pageController.hasClients) {
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 2,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: isActive ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive
                            ? activeColor
                            : colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.35,
                              ),
                        borderRadius: AppRadius.full,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    ThemeData theme,
    AppColors appColors,
    MapStatusAlertItem item,
  ) {
    final isDanger = item.severity == MapStatusAlertSeverity.danger;
    final bgColor = isDanger
        ? appColors.dangerContainer.withValues(alpha: 0.95)
        : appColors.warningContainer.withValues(alpha: 0.95);
    final borderColor = isDanger
        ? appColors.dangerBorder
        : appColors.warningBorder;
    final iconColor = isDanger ? appColors.danger : appColors.warning;
    final textColor = isDanger
        ? appColors.onDangerContainer
        : appColors.onWarningContainer;

    final canTap = widget.onAlertTap != null && item.targetPatient != null;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.md,
        boxShadow: [
          BoxShadow(
            color: appColors.softShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.md,
          side: BorderSide(color: borderColor, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canTap ? () => widget.onAlertTap!(item.targetPatient!) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(item.icon, color: iconColor, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.badgeLabel(context, color: textColor),
                  ),
                ),
                if (canTap) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: iconColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
