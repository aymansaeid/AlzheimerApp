import 'package:material_ui/material_ui.dart';
import '../../domain/entities/permission_guard_snapshot.dart';
import '../models/permission_overlay_content.dart';
import 'permission_overlay_body.dart';
import 'permission_overlay_footer.dart';
import 'permission_overlay_header.dart';

class PermissionOverlayScreen extends StatelessWidget {
  final PermissionGuardSnapshot snapshot;
  final bool isChecking;
  final bool isRequesting;
  final VoidCallback onPrimaryAction;
  final VoidCallback onRecheck;
  final VoidCallback onLogout;

  const PermissionOverlayScreen({
    super.key,
    required this.snapshot,
    required this.isChecking,
    required this.isRequesting,
    required this.onPrimaryAction,
    required this.onRecheck,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocking =
        snapshot.currentBlockingPermission ??
        RequiredPermissionType.notification;
    final content = PermissionOverlayContent.from(
      type: blocking,
      role: snapshot.role,
      isPermanentlyDenied: snapshot.isCurrentPermanentlyDenied,
      colorScheme: theme.colorScheme,
    );

    final roleLabel = snapshot.role == UserPermissionRole.patient
        ? 'Hasta Güvenliği'
        : 'Takipçi Bildirimleri';

    final currentStep = (snapshot.completedStepsCount + 1).clamp(
      1,
      snapshot.totalRequiredSteps,
    );
    final stepLabel = snapshot.totalRequiredSteps > 1
        ? 'Adım $currentStep / ${snapshot.totalRequiredSteps}'
        : 'Zorunlu İzin';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              PermissionOverlayHeader(
                roleLabel: roleLabel,
                stepLabel: stepLabel,
                isLogoutDisabled: isRequesting,
                onLogout: onLogout,
              ),
              Expanded(
                child: PermissionOverlayBody(
                  blockingPermission: blocking,
                  content: content,
                ),
              ),
              PermissionOverlayFooter(
                primaryButtonLabel: content.primaryButtonLabel,
                isChecking: isChecking,
                isRequesting: isRequesting,
                onPrimaryAction: onPrimaryAction,
                onRecheck: onRecheck,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
