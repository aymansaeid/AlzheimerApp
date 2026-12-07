import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../domain/entities/patient_entity.dart';

class ExpandablePatientMarker extends StatelessWidget {
  final PatientEntity patient;
  final bool isSelected;
  final double scale;
  final VoidCallback onTap;

  const ExpandablePatientMarker({
    super.key,
    required this.patient,
    required this.isSelected,
    this.scale = 1.0,
    required this.onTap,
  });

  static bool hasProfilePhoto(PatientEntity patient) {
    final trimmedUrl = patient.profilePhotoUrl?.trim();
    return trimmedUrl != null && trimmedUrl.isNotEmpty;
  }

  static double markerWidth(PatientEntity patient) =>
      hasProfilePhoto(patient) ? 96.0 : 60.0;

  static double markerHeight(PatientEntity patient) =>
      hasProfilePhoto(patient) ? 100.0 : 64.0;

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  Widget _buildAvatar(BuildContext context, double radius, Color accentColor) {
    final theme = Theme.of(context);
    final trimmedUrl = patient.profilePhotoUrl?.trim();
    final hasImage = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final size = radius * 2;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.surface,
      child: Text(
        _getInitials(patient.name),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.72,
          color: accentColor,
        ),
      ),
    );

    if (!hasImage) return fallback;

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: AppCachedImage(
          imageUrl: trimmedUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.15),
          placeholderBuilder: (_) => fallback,
          errorBuilder: (_) => fallback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    final isOut = patient.isOutOfSafeZone;
    final themeColor = isOut ? appColors.danger : appColors.info;
    final effectiveScale = isSelected ? scale * 1.12 : scale;
    final hasPhoto = hasProfilePhoto(patient);
    final avatarRadius = hasPhoto ? 32.0 : 18.0;
    final borderPadding = hasPhoto ? 3.5 : 2.5;
    final selectedHaloPadding = hasPhoto ? 4.5 : 3.5;
    final pointerWidth = hasPhoto ? 18.0 : 14.0;
    final pointerHeight = hasPhoto ? 10.0 : 8.0;
    const pointerOverlap = 2.0;
    final ringDiameter = (avatarRadius + borderPadding) * 2;
    final ringBottom = pointerHeight - pointerOverlap;
    final pinWidth = ringDiameter + (selectedHaloPadding * 2);
    final pinHeight = ringBottom + ringDiameter + selectedHaloPadding;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Transform.scale(
        scale: effectiveScale,
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: onTap,
          child: SizedBox(
            width: pinWidth,
            height: pinHeight,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                if (isSelected)
                  Positioned(
                    bottom: ringBottom - selectedHaloPadding,
                    child: Container(
                      width: ringDiameter + (selectedHaloPadding * 2),
                      height: ringDiameter + (selectedHaloPadding * 2),
                      decoration: BoxDecoration(
                        color: themeColor.withValues(alpha: 0.28),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  child: CustomPaint(
                    size: Size(pointerWidth, pointerHeight),
                    painter: _MarkerPointerPainter(color: themeColor),
                  ),
                ),
                Positioned(
                  bottom: ringBottom,
                  child: Container(
                    padding: EdgeInsets.all(borderPadding),
                    decoration: BoxDecoration(
                      color: themeColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: appColors.softShadow,
                          blurRadius: isSelected ? 10 : 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: _buildAvatar(context, avatarRadius, themeColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkerPointerPainter extends CustomPainter {
  final Color color;

  const _MarkerPointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MarkerPointerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
