import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/onboarding_slide.dart';
import '../bloc/app_onboarding/app_onboarding_cubit.dart';
import '../bloc/app_onboarding/app_onboarding_state.dart';
import '../widgets/onboarding_slide_content.dart';

class AppOnboardingScreen extends StatefulWidget {
  const AppOnboardingScreen({super.key});

  @override
  State<AppOnboardingScreen> createState() => _AppOnboardingScreenState();
}

class _AppOnboardingScreenState extends State<AppOnboardingScreen> {
  late final PageController _pageController;

  static const List<OnboardingSlide> _slides = [
    OnboardingSlide(
      title: "AlzCare'e Hoş Geldiniz",
      subtitle: 'Güvenli Bakım ve Takip',
      description:
          'Sevdiklerinizin günlük güvenliğini korumanız, ilaç düzenini takip etmeniz ve aile bireyleriyle bağlantıda kalmanız için tasarlandı.',
      icon: Icons.health_and_safety_rounded,
      accentColor: Color(0xFF1D9E75),
      highlights: [
        'Hasta ve bakım verenler için sade, erişilebilir arayüz',
        'Günlük ilaç saatlerini düzenli takip ve hatırlatma desteği',
        'Aile üyeleri ve bakım ekibiyle tek noktadan güvenli iletişim',
      ],
    ),
    OnboardingSlide(
      title: 'Konum Takibi ve Güvenli Bölge',
      subtitle: 'Kesintisiz Koruma',
      description:
          'Olası kaybolma durumlarını önlemek ve acil anlarda hızlı müdahale edebilmek için konum erişimi kritik rol oynar.',
      icon: Icons.location_on_rounded,
      accentColor: Color(0xFF1D9E75),
      highlights: [
        'Hasta cihazında "Her Zaman" arka plan konum izni, ekran kapalıyken bile güvenli bölge kontrolü sağlar.',
        'Takipçi ve bakım veren cihazlarında konum izni, haritada kendi konumunuzu ve mesafenizi görmenize yardımcı olur.',
        'Konum verileri yalnızca yetkilendirilmiş bakım ağınızla paylaşılır.',
      ],
    ),
    OnboardingSlide(
      title: 'Hayati Bildirimler ve İlaç Alarmları',
      subtitle: 'Anlık Uyarılar',
      description:
          'Kritik durumlardan anında haberdar olmak ve ilaç dozlarının atlanmasını önlemek için bildirimler gereklidir.',
      icon: Icons.notifications_active_rounded,
      accentColor: Color(0xFFD85A30),
      highlights: [
        'Güvenli bölge dışına çıkıldığında bakım verenlere anında ihlal bildirimi gönderilir.',
        'İlaç saatleri geldiğinde zamanında sesli ve görsel uyarılar iletilir.',
        'Acil durum çağrıları ve önemli güncellemeler gecikmeden ekrana düşer.',
      ],
    ),
    OnboardingSlide(
      title: 'Güvenle Başlayın',
      subtitle: 'Adım Adım Kurulum',
      description:
          'Şimdi giriş yapabilirsiniz. Gerekli cihaz izinleri şu anda istenmeyecek; giriş ve kurulum sonrasında rolünüze göre adım adım sorulacaktır.',
      icon: Icons.verified_user_rounded,
      accentColor: Color(0xFF1D9E75),
      highlights: [
        'Hesabınıza giriş yaptıktan sonra Hasta veya Bakım Veren rolünüzü seçersiniz.',
        'Her izin, tam olarak ihtiyaç duyulduğu anda açık bir bilgilendirme ile istenir.',
        'İzin tercihlerinizi dilediğiniz zaman cihaz ayarlarından yönetebilirsiniz.',
      ],
    ),
  ];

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
    final colorScheme = theme.colorScheme;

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
                  // Top bar with "Atla" button (hidden on last page)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!state.isLastPage)
                            TextButton(
                              onPressed: state.isCompleting
                                  ? null
                                  : cubit.complete,
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.onSurfaceVariant,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                  vertical: AppSpacing.sm,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text('Atla'),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Slides PageView
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: cubit.pageChanged,
                      itemBuilder: (context, index) {
                        return OnboardingSlideContent(slide: _slides[index]);
                      },
                    ),
                  ),

                  // Bottom navigation area: dots + primary button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xxl,
                      AppSpacing.md,
                      AppSpacing.xxl,
                      AppSpacing.xxl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (index) {
                            final isActive = index == state.currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                              ),
                              width: isActive ? 28 : 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant,
                                borderRadius: AppRadius.full,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                state.isCompleting ? null : cubit.nextPage,
                            child: state.isCompleting
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(state.isLastPage ? 'Başla' : 'İleri'),
                          ),
                        ),
                      ],
                    ),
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
