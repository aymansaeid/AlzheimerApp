import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/theme/theme_cubit.dart';
import 'package:mobile/core/widgets/tab_scroll_to_top_scope.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';

import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../widgets/profile_action_buttons.dart';
import '../widgets/profile_bloc_listener_helper.dart';
import '../widgets/profile_header_section.dart';
import '../widgets/profile_info_card.dart';
import '../widgets/theme_mode_selector_sheet.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _resetScrollToTop() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const EditProfileScreen()),
    );
    if (updated == true) {
      _resetScrollToTop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggingOut = context.select<AuthBloc, bool>(
      (bloc) =>
          bloc.state is AuthAuthenticated &&
          (bloc.state as AuthAuthenticated).isLoggingOut,
    );

    return BlocProvider(
      create: (_) => getIt<ProfileBloc>(),
      child: PopScope(
        canPop: !isLoggingOut,
        child: Scaffold(
          appBar: AppBar(title: const Text('Profil'), centerTitle: true),
          body: BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (previous, current) =>
                current is AuthAuthenticated || previous is! AuthAuthenticated,
            builder: (context, authState) {
              if (authState is AuthLoading ||
                  authState is AuthUnauthenticated ||
                  authState is AuthInitial) {
                return const Center(child: CircularProgressIndicator());
              }

              if (authState is! AuthAuthenticated) {
                return const Center(
                  child: Text('Kullanıcı bilgisi yüklenemedi.'),
                );
              }

              final user = authState.user;

              return BlocConsumer<ProfileBloc, ProfileState>(
                listener: handleProfileBlocCommonSideEffects,
                builder: (context, profileState) {
                  return AbsorbPointer(
                    absorbing: authState.isLoggingOut,
                    child: TabScrollToTopListener(
                      controller: _scrollController,
                      builder: (context, scrollController) =>
                          SingleChildScrollView(
                            controller: scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          ProfileHeaderSection(
                            user: user,
                            isAvatarLoading: profileState.isAvatarLoading,
                          ),
                          const SizedBox(height: 32),
                          BlocBuilder<ThemeCubit, ThemeMode>(
                            builder: (context, themeMode) {
                              return ProfileInfoCard(
                                user: user,
                                themeMode: themeMode,
                                onThemeTap: () =>
                                    showThemeModeSelectorSheet(context),
                              );
                            },
                          ),
                          const SizedBox(height: 32),
                          ProfileActionButtons(
                            isLoggingOut: authState.isLoggingOut,
                            onEditProfile: authState.isLoggingOut
                                ? null
                                : _openEditProfile,
                            onLogout: authState.isLoggingOut
                                ? null
                                : () => context.read<AuthBloc>().add(
                                    AuthLogoutRequested(),
                                  ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
