import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MapNoLocationBanner extends StatelessWidget {
  final VoidCallback onTap;

  const MapNoLocationBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 88,
      bottom: 24,
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
        elevation: 3,
        borderRadius: AppRadius.lg,
        child: InkWell(
          borderRadius: AppRadius.lg,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _warningIcon(context),
                const SizedBox(width: 8),
                Expanded(child: _messageText(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _warningIcon(BuildContext context) {
    return Icon(
      Icons.location_off_outlined,
      size: 20,
      color: Theme.of(context).appColors.warning,
    );
  }

  Widget _messageText(BuildContext context) {
    return Text(
      'Henüz konum bilgisi yok. Kendi konumunuzu görmek için dokunun.',
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
