import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class DosageUnitOption {
  final String label;
  final String? description;
  final IconData icon;

  const DosageUnitOption({
    required this.label,
    this.description,
    required this.icon,
  });
}

class ParsedDosage {
  final String amount;
  final String unit;
  final bool isCustomUnit;

  const ParsedDosage({
    required this.amount,
    required this.unit,
    required this.isCustomUnit,
  });
}

class DosageSelector extends StatefulWidget {
  final TextEditingController amountController;
  final TextEditingController customUnitController;
  final String selectedUnit;
  final bool isCustomUnit;
  final ValueChanged<String> onUnitChanged;
  final ValueChanged<bool> onCustomUnitModeChanged;

  const DosageSelector({
    super.key,
    required this.amountController,
    required this.customUnitController,
    required this.selectedUnit,
    required this.isCustomUnit,
    required this.onUnitChanged,
    required this.onCustomUnitModeChanged,
  });

  static const String customUnitKey = 'Diğer';
  static const String defaultUnit = 'Hap';

  static const List<DosageUnitOption> units = [
    DosageUnitOption(
      label: 'Hap',
      description: 'Standart hap / draje',
      icon: Icons.medication_outlined,
    ),
    DosageUnitOption(
      label: 'Tablet',
      description: 'Tablet / çiğneme tableti',
      icon: Icons.circle_outlined,
    ),
    DosageUnitOption(
      label: 'Kapsül',
      description: 'Jelatin veya sert kapsül',
      icon: Icons.medication_liquid_outlined,
    ),
    DosageUnitOption(
      label: 'mg',
      description: 'Miligram',
      icon: Icons.scale_outlined,
    ),
    DosageUnitOption(
      label: 'mcg',
      description: 'Mikrogram',
      icon: Icons.scale_outlined,
    ),
    DosageUnitOption(
      label: 'g',
      description: 'Gram',
      icon: Icons.scale_outlined,
    ),
    DosageUnitOption(
      label: 'ml',
      description: 'Mililitre (şurup / sıvı)',
      icon: Icons.water_drop_outlined,
    ),
    DosageUnitOption(
      label: 'Damla',
      description: 'Göz, kulak veya ağız damlası',
      icon: Icons.opacity_outlined,
    ),
    DosageUnitOption(
      label: 'Ölçek',
      description: 'İlaç ölçü kaşığı / kapağı',
      icon: Icons.local_drink_outlined,
    ),
    DosageUnitOption(
      label: 'Çay Kaşığı',
      description: 'Yaklaşık 5 ml',
      icon: Icons.soup_kitchen_outlined,
    ),
    DosageUnitOption(
      label: 'Tatlı Kaşığı',
      description: 'Yaklaşık 10 ml',
      icon: Icons.soup_kitchen_outlined,
    ),
    DosageUnitOption(
      label: 'Yemek Kaşığı',
      description: 'Yaklaşık 15 ml',
      icon: Icons.soup_kitchen_outlined,
    ),
    DosageUnitOption(
      label: 'Puf',
      description: 'İnhaler veya burun spreyi',
      icon: Icons.air_outlined,
    ),
    DosageUnitOption(
      label: 'Bant',
      description: 'Transdermal flaster / bant',
      icon: Icons.healing_outlined,
    ),
    DosageUnitOption(
      label: 'Ünite (IU)',
      description: 'İnsülin veya vitamin ünitesi',
      icon: Icons.science_outlined,
    ),
    DosageUnitOption(
      label: 'Doz',
      description: 'Genel tek seferlik doz',
      icon: Icons.vaccines_outlined,
    ),
  ];

  static const List<String> quickAmounts = ['0.5', '1', '2', '5', '10'];

  static ParsedDosage parse(String rawDosage) {
    final trimmed = rawDosage.trim();
    if (trimmed.isEmpty) {
      return const ParsedDosage(
        amount: '',
        unit: defaultUnit,
        isCustomUnit: false,
      );
    }

    final match = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(.*)$').firstMatch(trimmed);
    if (match == null) {
      return ParsedDosage(
        amount: '',
        unit: trimmed,
        isCustomUnit: true,
      );
    }

    final amount = match.group(1)!.replaceAll(',', '.');
    final rawUnit = match.group(2)!.trim();

    if (rawUnit.isEmpty) {
      return ParsedDosage(
        amount: amount,
        unit: defaultUnit,
        isCustomUnit: false,
      );
    }

    final normalizedRaw = rawUnit.toLowerCase();
    for (final option in units) {
      if (option.label.toLowerCase() == normalizedRaw) {
        return ParsedDosage(
          amount: amount,
          unit: option.label,
          isCustomUnit: false,
        );
      }
    }

    return ParsedDosage(
      amount: amount,
      unit: rawUnit,
      isCustomUnit: true,
    );
  }

  static String format({
    required String amount,
    required String unit,
  }) {
    final normalizedAmount = amount.trim().replaceAll(',', '.');
    final trimmedUnit = unit.trim();
    if (normalizedAmount.isEmpty) return trimmedUnit;
    if (trimmedUnit.isEmpty) return normalizedAmount;
    return '$normalizedAmount $trimmedUnit';
  }

  @override
  State<DosageSelector> createState() => _DosageSelectorState();
}

class _DosageSelectorState extends State<DosageSelector> {
  Future<void> _openUnitPicker() async {
    FocusScope.of(context).unfocus();

    final primaryColor = Theme.of(context).colorScheme.primary;
    final currentUnit = widget.isCustomUnit
        ? DosageSelector.customUnitKey
        : widget.selectedUnit;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        Text(
                          'Ölçü Birimi Seçin',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        ...DosageSelector.units.map((option) {
                          final isSelected =
                              !widget.isCustomUnit &&
                              currentUnit == option.label;
                          return ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryColor.withValues(alpha: 0.12)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                option.icon,
                                color: isSelected
                                    ? primaryColor
                                    : Colors.black54,
                              ),
                            ),
                            title: Text(
                              option.label,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? primaryColor
                                    : Colors.black87,
                              ),
                            ),
                            subtitle: option.description != null
                                ? Text(
                                    option.description!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  )
                                : null,
                            trailing: isSelected
                                ? Icon(Icons.check_circle, color: primaryColor)
                                : null,
                            onTap: () {
                              widget.onCustomUnitModeChanged(false);
                              widget.onUnitChanged(option.label);
                              Navigator.of(sheetContext).pop();
                            },
                          );
                        }),
                        const Divider(height: 16),
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: widget.isCustomUnit
                                  ? primaryColor.withValues(alpha: 0.12)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.edit_outlined,
                              color: widget.isCustomUnit
                                  ? primaryColor
                                  : Colors.black54,
                            ),
                          ),
                          title: Text(
                            'Diğer (Elle gir)',
                            style: TextStyle(
                              fontWeight: widget.isCustomUnit
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: widget.isCustomUnit
                                  ? primaryColor
                                  : Colors.black87,
                            ),
                          ),
                          subtitle: Text(
                            'Listede olmayan bir ölçü yazın',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          trailing: widget.isCustomUnit
                              ? Icon(Icons.check_circle, color: primaryColor)
                              : null,
                          onTap: () {
                            widget.onCustomUnitModeChanged(true);
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final displayUnit = widget.isCustomUnit
        ? DosageSelector.customUnitKey
        : widget.selectedUnit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: widget.amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_DecimalAmountInputFormatter()],
                validator: (value) {
                  final text = (value ?? '').trim().replaceAll(',', '.');
                  if (text.isEmpty) {
                    return 'Miktar girin';
                  }
                  final parsed = double.tryParse(text);
                  if (parsed == null || parsed <= 0) {
                    return 'Geçerli sayı';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Miktar',
                  hintText: 'Örn: 1',
                  prefixIcon: Icon(Icons.science, color: primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: primaryColor, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: _openUnitPicker,
                borderRadius: BorderRadius.circular(16),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Birim',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          displayUnit,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: primaryColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: DosageSelector.quickAmounts.map((preset) {
            return ActionChip(
              label: Text(preset),
              visualDensity: VisualDensity.compact,
              backgroundColor: Colors.white,
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onPressed: () {
                widget.amountController.text = preset;
                widget.amountController.selection = TextSelection.fromPosition(
                  TextPosition(offset: preset.length),
                );
              },
            );
          }).toList(),
        ),
        if (widget.isCustomUnit) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: widget.customUnitController,
            validator: (value) {
              if (!widget.isCustomUnit) return null;
              if (value == null || value.trim().isEmpty) {
                return 'Lütfen ölçü birimini yazın';
              }
              return null;
            },
            decoration: InputDecoration(
              labelText: 'Özel Birim (Örn: Ampul, Şase)',
              prefixIcon: Icon(Icons.edit_outlined, color: primaryColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: primaryColor, width: 2),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ],
    );
  }
}

class _DecimalAmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = newValue.text.replaceAll(',', '.');
    if (normalized.isEmpty) {
      return newValue.copyWith(text: '');
    }

    if (!RegExp(r'^\d*\.?\d*$').hasMatch(normalized)) {
      return oldValue;
    }

    return newValue.copyWith(
      text: normalized,
      selection: TextSelection.collapsed(
        offset: normalized.length < newValue.selection.baseOffset
            ? normalized.length
            : newValue.selection.baseOffset,
      ),
    );
  }
}
