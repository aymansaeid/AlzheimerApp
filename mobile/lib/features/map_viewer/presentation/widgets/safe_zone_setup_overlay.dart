import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/safe_zone_calculator.dart';

class SafeZoneSetupOverlay extends StatefulWidget {
  static const double circleDiameter = 240.0;
  static const double circleRadius = circleDiameter / 2.0;
  static const List<String> _quickNames = [
    'Ev',
    'Park',
    'Yakın Evi',
    'Hastane',
  ];

  final String patientName;
  final String? initialName;
  final double currentRadiusInMeters;
  final bool hasExistingSafeZone;
  final ValueChanged<String> onSave;
  final VoidCallback onCancel;
  final VoidCallback onRemove;

  const SafeZoneSetupOverlay({
    super.key,
    required this.patientName,
    this.initialName,
    required this.currentRadiusInMeters,
    required this.hasExistingSafeZone,
    required this.onSave,
    required this.onCancel,
    required this.onRemove,
  });

  @override
  State<SafeZoneSetupOverlay> createState() => _SafeZoneSetupOverlayState();
}

class _SafeZoneSetupOverlayState extends State<SafeZoneSetupOverlay> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void didUpdateWidget(covariant SafeZoneSetupOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialName != oldWidget.initialName &&
        widget.initialName != null &&
        widget.initialName != _nameController.text) {
      _nameController.text = widget.initialName!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _openNameSheet(BuildContext context) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                20 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.hasExistingSafeZone
                        ? 'Bölgeyi Güncelle'
                        : 'Güvenli Bölgeyi Adlandır',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.patientName} • Yarıçap: ${SafeZoneCalculator.formatRadius(widget.currentRadiusInMeters)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    autofocus: !widget.hasExistingSafeZone,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Bölge adı (örn. Ev, Park)',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      prefixIcon: Icon(
                        Icons.label_outline,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: SafeZoneSetupOverlay._quickNames.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final suggestion =
                            SafeZoneSetupOverlay._quickNames[index];
                        final isSelected =
                            _nameController.text.trim() == suggestion;
                        return InkWell(
                          onTap: () {
                            _nameController.text = suggestion;
                            _nameController.selection =
                                TextSelection.fromPosition(
                              TextPosition(offset: suggestion.length),
                            );
                            setSheetState(() {});
                          },
                          borderRadius: AppRadius.lg,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: AppRadius.lg,
                            ),
                            child: Text(
                              suggestion,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.primary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Geri'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            final trimmed = _nameController.text.trim();
                            Navigator.of(sheetContext).pop();
                            widget.onSave(
                              trimmed.isEmpty ? 'Güvenli Bölge' : trimmed,
                            );
                          },
                          child: Text(
                            widget.hasExistingSafeZone ? 'Güncelle' : 'Kaydet',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    return Stack(
      children: [
        // 1. Üstte ince canlı yarıçap ve yönlendirme hapı
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.96),
                  borderRadius: AppRadius.xxl,
                  boxShadow: [
                    BoxShadow(
                      color: appColors.softShadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.radar,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      SafeZoneCalculator.formatRadius(
                        widget.currentRadiusInMeters,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '• Haritayı kaydırıp yakınlaştırın',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 2. Ekranın tam merkezindeki sabit çember (Harita etkileşimini engellemez)
        Center(
          child: IgnorePointer(
            child: Container(
              width: SafeZoneSetupOverlay.circleDiameter,
              height: SafeZoneSetupOverlay.circleDiameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primary.withValues(alpha: 0.18),
                border: Border.all(color: colorScheme.primary, width: 2.5),
              ),
              child: Center(
                child: Icon(
                  Icons.add,
                  color: colorScheme.primary,
                  size: 28,
                ),
              ),
            ),
          ),
        ),

        // 3. Altta sade tek satırlı aksiyon çubuğu
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Card(
            elevation: 8,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  if (widget.hasExistingSafeZone) ...[
                    Tooltip(
                      message: 'Güvenli Bölgeyi Sil',
                      child: Semantics(
                        button: true,
                        label: 'Güvenli bölgeyi sil',
                        child: OutlinedButton(
                          style: AppButtonStyles.squareDestructiveOutlined(
                            context,
                          ),
                          onPressed: widget.onRemove,
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onCancel,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('İptal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _openNameSheet(context),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Onayla'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
