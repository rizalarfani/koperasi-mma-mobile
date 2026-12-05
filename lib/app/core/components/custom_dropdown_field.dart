import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_input_decoration.dart';
import '../theme/text_styles.dart';

/// Dropdown dengan label di atasnya, tampilan sama dengan [CustomTextField].
class CustomDropdownField extends StatelessWidget {
  final String label;
  final String hint;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;

  const CustomDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          onChanged: onChanged,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 22,
            color: AppColors.textDark,
          ),
          borderRadius: BorderRadius.circular(10),
          style: AppTextStyles.fieldText,
          decoration: AppInputDecoration.build(
            hint: hint,
            hintStyle: AppTextStyles.fieldText.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
        ),
      ],
    );
  }
}
