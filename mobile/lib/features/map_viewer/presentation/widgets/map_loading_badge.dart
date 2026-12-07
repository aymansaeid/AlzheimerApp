import 'package:material_ui/material_ui.dart';

class MapLoadingBadge extends StatelessWidget {
  const MapLoadingBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return const Positioned(
      top: 16,
      right: 16,
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
    );
  }
}
