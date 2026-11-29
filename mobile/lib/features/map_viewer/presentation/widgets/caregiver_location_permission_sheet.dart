import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../location_tracking/data/services/location_permission_service.dart';

class CaregiverLocationPermissionSheet extends StatefulWidget {
  final LocationAccessStatus initialStatus;
  final LocationPermissionService permissionService;

  const CaregiverLocationPermissionSheet({
    super.key,
    required this.initialStatus,
    required this.permissionService,
  });

  @override
  State<CaregiverLocationPermissionSheet> createState() =>
      _CaregiverLocationPermissionSheetState();
}

class _CaregiverLocationPermissionSheetState
    extends State<CaregiverLocationPermissionSheet> {
  late LocationAccessStatus _status;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  String get _primaryButtonLabel {
    switch (_status) {
      case LocationAccessStatus.serviceDisabled:
        return 'Konum Servisini Aç';
      case LocationAccessStatus.deniedForever:
        return 'Ayarları Aç';
      case LocationAccessStatus.denied:
      case LocationAccessStatus.whileInUseOnly:
      case LocationAccessStatus.granted:
        return 'Konum İzni Ver';
    }
  }

  Future<void> _onPrimaryPressed() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      if (_status == LocationAccessStatus.serviceDisabled ||
          _status == LocationAccessStatus.deniedForever) {
        await widget.permissionService.openSettings();
        return;
      }

      final updatedStatus = await widget.permissionService.requestPermission(
        requireAlways: false,
      );
      if (!mounted) return;

      if (updatedStatus == LocationAccessStatus.granted) {
        Navigator.of(context).pop(true);
        return;
      }

      setState(() => _status = updatedStatus);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.md,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: AppRadius.full,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.my_location_rounded,
                  size: 32,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Haritada Kendi Konumunuzu Görün',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Konum izni vererek hastanızla aranızdaki konumu haritada anlık görebilirsiniz. İzin vermezseniz hastalarınızın konumunu takip etmeye devam edebilirsiniz.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xxl),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _onPrimaryPressed,
              child: _isSubmitting
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Text(_primaryButtonLabel),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: const Text('Şimdilik Geç'),
            ),
          ],
        ),
      ),
    );
  }
}
