import 'package:material_ui/material_ui.dart';
import '../../domain/entities/permission_guard_snapshot.dart';

class PermissionBulletItem {
  final IconData icon;
  final String title;
  final String subtitle;

  const PermissionBulletItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class PermissionOverlayContent {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final String primaryButtonLabel;
  final String? settingsPathCallout;
  final List<PermissionBulletItem> bullets;

  const PermissionOverlayContent({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.primaryButtonLabel,
    this.settingsPathCallout,
    required this.bullets,
  });

  factory PermissionOverlayContent.from({
    required RequiredPermissionType type,
    required UserPermissionRole role,
    required bool isPermanentlyDenied,
    required ColorScheme colorScheme,
  }) {
    switch (type) {
      case RequiredPermissionType.locationService:
        return PermissionOverlayContent(
          icon: Icons.location_off_rounded,
          accentColor: colorScheme.error,
          title: 'Konum Servisi Kapalı',
          description:
              'Güvenliğiniz için telefonunuzun konum servisinin (GPS) açık olması gerekmektedir.',
          primaryButtonLabel: 'Konum Servisini Aç',
          bullets: const [
            PermissionBulletItem(
              icon: Icons.shield_outlined,
              title: 'Güvenli Bölge Koruması',
              subtitle:
                  'Belirlenen güvenli alanların dışına çıkıldığında yakınlarınıza anında haber verilir.',
            ),
            PermissionBulletItem(
              icon: Icons.emergency_share_outlined,
              title: 'Acil Durum Konumu',
              subtitle:
                  'İhtiyaç anında konumunuz bakım ekibinizle güvenle paylaşılır.',
            ),
          ],
        );

      case RequiredPermissionType.locationForeground:
        return PermissionOverlayContent(
          icon: Icons.my_location_rounded,
          accentColor: colorScheme.primary,
          title: 'Konum İzni Gerekli',
          description:
              'Güvenli alan kontrollerinin yapılabilmesi ve konumunuzun korunabilmesi için konum izni vermeniz gerekir.',
          primaryButtonLabel: isPermanentlyDenied
              ? 'Ayarları Aç'
              : 'Konum İzni Ver',
          bullets: const [
            PermissionBulletItem(
              icon: Icons.map_outlined,
              title: 'Anlık Güvenlik Kontrolü',
              subtitle:
                  'Harita ve güvenli bölge takibi konum izni olmadan çalışamaz.',
            ),
            PermissionBulletItem(
              icon: Icons.lock_outline_rounded,
              title: 'Gizlilik Güvencesi',
              subtitle:
                  'Konum bilginiz yalnızca yetkili takipçilerinizle paylaşılır.',
            ),
          ],
        );

      case RequiredPermissionType.locationAlways:
        return PermissionOverlayContent(
          icon: Icons.share_location_rounded,
          accentColor: colorScheme.primary,
          title: 'Arka Plan Konum İzni Gerekli',
          description:
              'Uygulama kapalıyken veya ekran kilitliyken de güvenliğinizin korunması için konum iznini "Her Zaman" olarak seçmeniz gerekir.',
          primaryButtonLabel: isPermanentlyDenied
              ? 'Ayarları Aç'
              : 'Arka Plan İznini Aç',
          settingsPathCallout: 'Ayarlar → Konum → Her Zaman İzin Ver',
          bullets: const [
            PermissionBulletItem(
              icon: Icons.verified_user_outlined,
              title: 'Kesintisiz Koruma',
              subtitle:
                  'Telefonunuz cebinizdeyken bile güvenli bölge ihlalleri anında tespit edilir.',
            ),
            PermissionBulletItem(
              icon: Icons.info_outline_rounded,
              title: 'Neden "Her Zaman"?',
              subtitle:
                  'Sadece uygulama açıkken verilen izin arka plan güvenliği için yeterli değildir.',
            ),
          ],
        );

      case RequiredPermissionType.notification:
        final isPatient = role == UserPermissionRole.patient;
        return PermissionOverlayContent(
          icon: Icons.notifications_active_rounded,
          accentColor: colorScheme.error,
          title: 'Bildirim İzni Zorunludur',
          description: isPatient
              ? 'İlaç saatlerinizi kaçırmamanız ve acil durum uyarılarını alabilmeniz için bildirim izni gereklidir.'
              : 'Takip ettiğiniz kişinin güvenli bölge ihlallerini, acil durum (SOS) çağrılarını ve ilaç gecikmelerini anında öğrenebilmeniz için bildirim izni gereklidir.',
          primaryButtonLabel: isPermanentlyDenied
              ? 'Ayarları Aç'
              : 'Bildirim İzni Ver',
          bullets: isPatient
              ? const [
                  PermissionBulletItem(
                    icon: Icons.medication_outlined,
                    title: 'Zamanında İlaç Hatırlatıcıları',
                    subtitle:
                        'İlaç saatleriniz geldiğinde telefonunuz size sesli ve görsel uyarı verir.',
                  ),
                  PermissionBulletItem(
                    icon: Icons.group_outlined,
                    title: 'Bakım Ekibi Uyarıları',
                    subtitle:
                        'Yakınlarınızdan ve bakım ekibinizden gelen önemli bildirimler size ulaşır.',
                  ),
                ]
              : const [
                  PermissionBulletItem(
                    icon: Icons.sos_rounded,
                    title: 'Acil Durum (SOS) Çağrıları',
                    subtitle:
                        'Hasta Acil Durum butonuna bastığında konumuyla birlikte anında yüksek öncelikli uyarı alırsınız.',
                  ),
                  PermissionBulletItem(
                    icon: Icons.warning_amber_rounded,
                    title: 'Güvenli Bölge İhlalleri',
                    subtitle:
                        'Hasta güvenli alanın dışına çıktığında anında acil bildirim alırsınız.',
                  ),
                  PermissionBulletItem(
                    icon: Icons.medication_outlined,
                    title: 'İlaç Gecikmesi Uyarıları',
                    subtitle:
                        'İlaç dozları geciktiğinde veya atlandığında hemen bilgilendirilirsiniz.',
                  ),
                ],
        );

      case RequiredPermissionType.exactAlarm:
        return PermissionOverlayContent(
          icon: Icons.alarm_on_rounded,
          accentColor: colorScheme.primary,
          title: 'Zamanında Hatırlatıcı İzni',
          description:
              'İlaç bildirimlerinin telefon uyku modundayken ve internet kapalıyken bile tam dakikasında gelmesi için bu izin gereklidir.',
          primaryButtonLabel: 'İzni Aç',
          settingsPathCallout:
              'Ayarlar → Alarmlar ve hatırlatıcılar → İzin ver',
          bullets: const [
            PermissionBulletItem(
              icon: Icons.schedule_rounded,
              title: 'Gecikmesiz İlaç Bildirimleri',
              subtitle:
                  'Sistem bildirimlerinizi gece boyunca uyku modunda ertelemeden tam saatinde gösterir.',
            ),
            PermissionBulletItem(
              icon: Icons.wifi_off_rounded,
              title: 'İnternet Olmadan da Çalışır',
              subtitle:
                  'Tablet veya telefon çevrimdışı olsa bile yerel ilaç bildirimleri zamanında ulaşır.',
            ),
          ],
        );

      case RequiredPermissionType.batteryOptimization:
        return PermissionOverlayContent(
          icon: Icons.battery_saver_rounded,
          accentColor: colorScheme.primary,
          title: 'Pil Optimizasyonunu Kapatın',
          description:
              'Uzun süre uygulama kapalı kaldığında işletim sisteminin ilaç bildirimlerini ve konum takibini durdurmaması için pil kısıtlamasının kaldırılması gerekir.',
          primaryButtonLabel: 'Pil Kısıtlamasını Kaldır',
          settingsPathCallout:
              'Huawei / Xiaomi cihazlarda ayrıca Uygulama Başlatma → Manuel Yönet (Arka planda çalış) ayarını açın.',
          bullets: const [
            PermissionBulletItem(
              icon: Icons.bedtime_off_outlined,
              title: 'Uyku Modunda Kesintisiz Çalışma',
              subtitle:
                  'Sabah ve gece ilaç hatırlatıcıları uygulama saatlerdir kapalı olsa da zamanında gelir.',
            ),
            PermissionBulletItem(
              icon: Icons.location_searching_rounded,
              title: 'Güvenilir Arka Plan Takibi',
              subtitle:
                  'Konum ve güvenli bölge kontrollerinin pil tasarrufu nedeniyle durdurulmasını önler.',
            ),
          ],
        );
    }
  }
}
