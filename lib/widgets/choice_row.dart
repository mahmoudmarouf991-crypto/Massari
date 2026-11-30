import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ChoiceOption {
  final String value;
  final String label;
  const ChoiceOption(this.value, this.label);
}

/// صف اختيارات (شبه chips) - اختيار واحد مع إمكانية إلغاء الاختيار بالضغط تاني
class ChoiceRow extends StatelessWidget {
  final List<ChoiceOption> options;
  final String? selected;
  final ValueChanged<String?> onChanged;
  final Color? activeColor;

  const ChoiceRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? AppColors.green;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((o) {
        final isOn = o.value == selected;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onChanged(isOn ? null : o.value),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isOn ? color : AppColors.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isOn ? color : AppColors.line),
            ),
            child: Text(
              o.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: isOn ? Colors.white : AppColors.inkSoft,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// زرار تشغيل/إيقاف بنفس شكل الاختيارات
class ToggleChip extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final Color? activeColor;

  const ToggleChip({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? AppColors.green;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: on ? color : AppColors.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? color : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: on ? Colors.white : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}
