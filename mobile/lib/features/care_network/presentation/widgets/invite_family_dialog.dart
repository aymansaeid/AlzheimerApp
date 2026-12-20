import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_error_view.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';

import '../bloc/care_network_bloc.dart';
import '../bloc/care_network_event.dart';
import '../bloc/care_network_state.dart';

class InviteFamilyDialog extends StatelessWidget {
  final CareNetworkBloc bloc;

  const InviteFamilyDialog({super.key, required this.bloc});

  static Future<void> show(
    BuildContext context, {
    required String patientId,
    required CareNetworkBloc bloc,
  }) {
    bloc.add(ClearGeneratedInvite());
    bloc.add(GenerateInviteClicked(patientId));

    return showDialog<void>(
      context: context,
      builder: (_) => InviteFamilyDialog(bloc: bloc),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: bloc,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xxl),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: BlocBuilder<CareNetworkBloc, CareNetworkState>(
            builder: (context, state) {
              if (state is CareNetworkLoaded) {
                if (state.isGeneratingCode) {
                  return const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text(
                        'Davet kodu oluşturuluyor...',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  );
                } else if (state.generatedCode != null) {
                  final code = state.generatedCode!;
                  final theme = Theme.of(context);

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Aile Üyesi Daveti',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Bu 6 haneli davet kodunu kopyalayıp davet etmek istediğiniz aile üyesiyle paylaşın.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      _inviteCode(theme, code),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          _closeButton(context),
                          const SizedBox(width: 12),
                          _copyButton(context, code),
                        ],
                      ),
                    ],
                  );
                }
              } else if (state is CareNetworkError) {
                return AppErrorView(
                  message: state.message,
                  padding: EdgeInsets.zero,
                  onRetry: () => Navigator.pop(context),
                  retryLabel: 'Kapat',
                );
              }

              return const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              );
            },
          ),
        ),
      ),
    );
  }

  Container _inviteCode(ThemeData theme, String code) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(
          alpha: 0.2,
        ),
        borderRadius: AppRadius.md,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Center(
        child: Text(
          code,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 4,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Expanded _closeButton(BuildContext context) {
    return Expanded(
      child: OutlinedButton(
        style: AppButtonStyles.mediumOutlined(
          context,
          borderRadius: AppRadius.lg,
        ),
        onPressed: () => Navigator.pop(context),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Kapat',
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
  }

  Expanded _copyButton(BuildContext context, String code) {
    return Expanded(
      child: ElevatedButton.icon(
        style: AppButtonStyles.mediumElevated(
          context,
          borderRadius: AppRadius.lg,
        ),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: code));
          AppSnackBar.showInfo(
            context,
            'Davet kodu kopyalandı!',
          );
        },
        icon: const Icon(Icons.copy, size: 18),
        label: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Kopyala',
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
  }
}
