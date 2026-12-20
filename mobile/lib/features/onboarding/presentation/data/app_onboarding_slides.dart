import 'package:material_ui/material_ui.dart';
import '../../domain/entities/onboarding_slide.dart';

const List<OnboardingSlide> appOnboardingSlides = [
  OnboardingSlide(
    title: "AlzCare'e Hoş Geldiniz",
    subtitle: 'Güvenli Bakım ve Takip',
    description:
        'Sevdiklerinizin günlük güvenliğini korumanız, ilaç düzenini takip etmeniz ve aile bireyleriyle bağlantıda kalmanız için tasarlandı.',
    icon: Icons.health_and_safety_rounded,
    accent: OnboardingAccent.primary,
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
    accent: OnboardingAccent.primary,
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
    accent: OnboardingAccent.error,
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
    accent: OnboardingAccent.primary,
    highlights: [
      'Hesabınıza giriş yaptıktan sonra Hasta veya Bakım Veren rolünüzü seçersiniz.',
      'Her izin, tam olarak ihtiyaç duyulduğu anda açık bir bilgilendirme ile istenir.',
      'İzin tercihlerinizi dilediğiniz zaman cihaz ayarlarından yönetebilirsiniz.',
    ],
  ),
];
