import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../bloc/app_onboarding/app_onboarding_cubit.dart';
import '../bloc/app_onboarding/app_onboarding_state.dart';
import '../data/app_onboarding_slides.dart';
import '../widgets/onboarding_bottom_controls.dart';
import '../widgets/onboarding_skip_bar.dart';
import '../widgets/onboarding_slide_content.dart';

class AppOnboardingScreen extends StatefulWidget {
  const AppOnboardingScreen({super.key});

  @override
  State<AppOnboardingScreen> createState() => _AppOnboardingScreenState();
}

class _AppOnboardingScreenState extends State<AppOnboardingScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocProvider(
      create: (_) => getIt<AppOnboardingCubit>(),
      child: BlocConsumer<AppOnboardingCubit, AppOnboardingState>(
        listener: (context, state) {
          if (state.isCompleted) {
            context.goNamed('login');
            return;
          }

          if (_pageController.hasClients) {
            final currentPageInController = _pageController.page?.round();
            if (currentPageInController != state.currentPage) {
              _pageController.animateToPage(
                state.currentPage,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          }
        },
        builder: (context, state) {
          final cubit = context.read<AppOnboardingCubit>();

          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: SafeArea(
              child: Column(
                children: [
                  OnboardingSkipBar(
                    visible: !state.isLastPage,
                    isDisabled: state.isCompleting,
                    onSkip: cubit.complete,
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: appOnboardingSlides.length,
                      onPageChanged: cubit.pageChanged,
                      itemBuilder: (context, index) {
                        return OnboardingSlideContent(
                          slide: appOnboardingSlides[index],
                        );
                      },
                    ),
                  ),
                  OnboardingBottomControls(
                    totalPages: appOnboardingSlides.length,
                    currentPage: state.currentPage,
                    isLastPage: state.isLastPage,
                    isCompleting: state.isCompleting,
                    onNext: cubit.nextPage,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
