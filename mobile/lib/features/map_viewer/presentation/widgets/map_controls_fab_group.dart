import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class MapControlsFabGroup extends StatelessWidget {
  final ValueListenable<double> mapRotationNotifier;
  final bool hasSelectedPatient;
  final bool selectedPatientHasSafeZones;
  final VoidCallback onResetNorth;
  final VoidCallback onCenterMyLocation;

  const MapControlsFabGroup({
    super.key,
    required this.mapRotationNotifier,
    required this.hasSelectedPatient,
    required this.selectedPatientHasSafeZones,
    required this.onResetNorth,
    required this.onCenterMyLocation,
  });

  @override
  Widget build(BuildContext context) {
    final bottomOffset = !hasSelectedPatient
        ? 24.0
        : (selectedPatientHasSafeZones ? 232.0 : 188.0);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      right: 16,
      bottom: bottomOffset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _northResetButton(),
          _centerLocationButton(context),
        ],
      ),
    );
  }

  Widget _northResetButton() {
    return ValueListenableBuilder<double>(
      valueListenable: mapRotationNotifier,
      builder: (context, rotation, child) {
        final normalized = rotation % 360;
        final isRotated =
            normalized.abs() > 1.0 && (normalized.abs() - 360).abs() > 1.0;

        return AnimatedScale(
          scale: isRotated ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: FloatingActionButton.small(
              heroTag: 'reset_north_fab',
              backgroundColor: Theme.of(context).colorScheme.surface,
              foregroundColor: Theme.of(context).appColors.danger,
              tooltip: 'Kuzeye Döndür',
              onPressed: onResetNorth,
              child: Transform.rotate(
                angle: rotation * (3.1415926535 / 180.0),
                child: const Icon(Icons.explore),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _centerLocationButton(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'center_my_location_fab',
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: Theme.of(context).appColors.info,
      tooltip: 'Konumuma Odaklan',
      onPressed: onCenterMyLocation,
      child: const Icon(Icons.my_location),
    );
  }
}
