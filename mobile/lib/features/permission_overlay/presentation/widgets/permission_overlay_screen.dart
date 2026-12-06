import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

import '../../domain/entities/permission_guard_snapshot.dart';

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
    final content = _PermissionContent.from(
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    _HeaderPill(
                      label: roleLabel,
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.12,
                      ),
                      foregroundColor: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    _HeaderPill(
                      label: stepLabel,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: theme.colorScheme.onSurfaceVariant,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: isRequesting ? null : onLogout,
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text(
                        'Çıkış Yap',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: Column(
                      key: ValueKey(blocking),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        Center(
                          child: Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: content.accentColor.withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: content.accentColor.withValues(
                                  alpha: 0.3,
                                ),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              content.icon,
                              size: 42,
                              color: content.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          content.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          content.description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                        if (content.settingsPathCallout != null) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.settings_suggest_rounded,
                                  color: theme.colorScheme.primary,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    content.settingsPathCallout!,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        ...content.bullets.map(
                          (bullet) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _BulletCard(
                              icon: bullet.icon,
                              title: bullet.title,
                              subtitle: bullet.subtitle,
                              accentColor: content.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: isRequesting ? null : onPrimaryAction,
                      child: isRequesting
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : Text(content.primaryButtonLabel),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: (isChecking || isRequesting)
                          ? null
                          : onRecheck,
                      style: AppButtonStyles.compactOutlined(
                        context,
                        foregroundColor: theme.colorScheme.onSurface,
                        borderColor: theme.colorScheme.outlineVariant,
                        minimumSize: const Size(64, 52),
                        borderRadius: AppRadius.lg,
                      ),
                      child: isChecking
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text('Kontrol Ediliyor...'),
                              ],
                            )
                          : const Text('İzni Verdim, Tekrar Kontrol Et'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gerekli izinler verildiğinde kaldığınız yerden devam edeceksiniz.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const _HeaderPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;

  const _BulletCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletItem {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BulletItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class _PermissionContent {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final String primaryButtonLabel;
  final String? settingsPathCallout;
  final List<_BulletItem> bullets;

  const _PermissionContent({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.primaryButtonLabel,
    this.settingsPathCallout,
    required this.bullets,
  });

  factory _PermissionContent.from({
    required RequiredPermissionType type,
    required UserPermissionRole role,
    required bool isPermanentlyDenied,
    required ColorScheme colorScheme,
  }) {
    switch (type) {
      case RequiredPermissionType.locationService:
        return _PermissionContent(
          icon: Icons.location_off_rounded,
          accentColor: colorScheme.error,
          title: 'Konum Servisi Kapalı',
          description:
              'Güvenliğiniz için telefonunuzun konum servisinin (GPS) açık olması gerekmektedir.',
          primaryButtonLabel: 'Konum Servisini Aç',
          bullets: [
            _BulletItem(
              icon: Icons.shield_outlined,
              title: 'Güvenli Bölge Koruması',
              subtitle:
                  'Belirlenen güvenli alanların dışına çıkıldığında yakınlarınıza anında haber verilir.',
            ),
            _BulletItem(
              icon: Icons.emergency_share_outlined,
              title: 'Acil Durum Konumu',
              subtitle:
                  'İhtiyaç anında konumunuz bakım ekibinizle güvenle paylaşılır.',
            ),
          ],
        );

      case RequiredPermissionType.locationForeground:
        return _PermissionContent(
          icon: Icons.my_location_rounded,
          accentColor: colorScheme.primary,
          title: 'Konum İzni Gerekli',
          description:
              'Güvenli alan kontrollerinin yapılabilmesi ve konumunuzun korunabilmesi için konum izni vermeniz gerekir.',
          primaryButtonLabel: isPermanentlyDenied
              ? 'Ayarları Aç'
              : 'Konum İzni Ver',
          bullets: const [
            _BulletItem(
              icon: Icons.map_outlined,
              title: 'Anlık Güvenlik Kontrolü',
              subtitle:
                  'Harita ve güvenli bölge takibi konum izni olmadan çalışamaz.',
            ),
            _BulletItem(
              icon: Icons.lock_outline_rounded,
              title: 'Gizlilik Güvencesi',
              subtitle:
                  'Konum bilginiz yalnızca yetkili takipçilerinizle paylaşılır.',
            ),
          ],
        );

      case RequiredPermissionType.locationAlways:
        return _PermissionContent(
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
            _BulletItem(
              icon: Icons.verified_user_outlined,
              title: 'Kesintisiz Koruma',
              subtitle:
                  'Telefonunuz cebinizdeyken bile güvenli bölge ihlalleri anında tespit edilir.',
            ),
            _BulletItem(
              icon: Icons.info_outline_rounded,
              title: 'Neden "Her Zaman"?',
              subtitle:
                  'Sadece uygulama açıkken verilen izin arka plan güvenliği için yeterli değildir.',
            ),
          ],
        );

      case RequiredPermissionType.notification:
        final isPatient = role == UserPermissionRole.patient;
        return _PermissionContent(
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
                  _BulletItem(
                    icon: Icons.medication_outlined,
                    title: 'Zamanında İlaç Hatırlatıcıları',
                    subtitle:
                        'İlaç saatleriniz geldiğinde telefonunuz size sesli ve görsel uyarı verir.',
                  ),
                  _BulletItem(
                    icon: Icons.group_outlined,
                    title: 'Bakım Ekibi Uyarıları',
                    subtitle:
                        'Yakınlarınızdan ve bakım ekibinizden gelen önemli bildirimler size ulaşır.',
                  ),
                ]
              : const [
                  _BulletItem(
                    icon: Icons.sos_rounded,
                    title: 'Acil Durum (SOS) Çağrıları',
                    subtitle:
                        'Hasta Acil Durum butonuna bastığında konumuyla birlikte anında yüksek öncelikli uyarı alırsınız.',
                  ),
                  _BulletItem(
                    icon: Icons.warning_amber_rounded,
                    title: 'Güvenli Bölge İhlalleri',
                    subtitle:
                        'Hasta güvenli alanın dışına çıktığında anında acil bildirim alırsınız.',
                  ),
                  _BulletItem(
                    icon: Icons.medication_outlined,
                    title: 'İlaç Gecikmesi Uyarıları',
                    subtitle:
                        'İlaç dozları geciktiğinde veya atlandığında hemen bilgilendirilirsiniz.',
                  ),
                ],
        );
    }
  }
}
