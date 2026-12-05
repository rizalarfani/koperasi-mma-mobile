import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'text_styles.dart';

/// Dekorasi input standar (outline abu-abu, radius 10) untuk seluruh form.
class AppInputDecoration {
  AppInputDecoration._();

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color),
      );

  static InputDecoration build({
    required String hint,
    TextStyle? hintStyle,
    Widget? suffixIcon,
    bool enabled = true,
    Color? borderColor,
    EdgeInsetsGeometry contentPadding =
        const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: hintStyle ??
          AppTextStyles.fieldText.copyWith(color: AppColors.textPlaceholder),
      filled: true,
      fillColor: enabled ? AppColors.surface : AppColors.disabledFill,
      isDense: true,
      contentPadding: contentPadding,
      suffixIcon: suffixIcon,
      border: _border(borderColor ?? AppColors.inputBorder),
      enabledBorder: _border(borderColor ?? AppColors.inputBorder),
      disabledBorder: _border(borderColor ?? AppColors.inputBorder),
      focusedBorder: _border(AppColors.primary),
    );
  }
}
