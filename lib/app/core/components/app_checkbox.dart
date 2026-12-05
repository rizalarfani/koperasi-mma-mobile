import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Checkbox kotak 20px (radius 4) sesuai desain Figma.
class AppCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const AppCheckbox({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: value ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: value ? AppColors.primary : AppColors.otpBorder,
              width: 1.5,
            ),
          ),
          child: value
              ? const Icon(Icons.check, size: 16, color: AppColors.surface)
              : null,
        ),
      ),
    );
  }
}
