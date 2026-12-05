import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_input_decoration.dart';
import '../theme/text_styles.dart';

/// Input teks dengan label di atasnya (sesuai desain form Figma).
///
/// - [enabled] false → tampilan disabled (latar abu-abu, teks redup).
/// - [multilineHeight] diisi → menjadi textarea setinggi nilai tersebut.
class CustomTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final double? multilineHeight;
  final Widget? suffixIcon;
  final Color? borderColor;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  /// Pembatas input, mis. hanya angka dan maksimal 6 karakter untuk PIN.
  final List<TextInputFormatter>? inputFormatters;

  /// Pesan galat (mis. dari validasi server) di bawah kolom; kolom ikut merah.
  final String? errorText;

  const CustomTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.multilineHeight,
    this.suffixIcon,
    this.borderColor,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.inputFormatters,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final isMultiline = multilineHeight != null;
    final fontSize = isMultiline ? 12.0 : 14.0;
    final textStyle = AppTextStyles.fieldText.copyWith(
      fontSize: fontSize,
      color: enabled ? AppColors.textDark : AppColors.disabledText,
    );

    final field = TextField(
      controller: controller,
      obscureText: obscureText,
      enabled: enabled,
      readOnly: readOnly,
      enableInteractiveSelection: !readOnly,
      onTap: onTap,
      keyboardType: isMultiline ? TextInputType.multiline : keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      style: textStyle,
      cursorColor: AppColors.primary,
      expands: isMultiline,
      maxLines: isMultiline ? null : 1,
      textAlignVertical: isMultiline ? TextAlignVertical.top : null,
      decoration: AppInputDecoration.build(
        hint: hint,
        enabled: enabled,
        suffixIcon: suffixIcon,
        borderColor: errorText != null ? AppColors.error : borderColor,
        hintStyle: AppTextStyles.fieldText.copyWith(
          fontSize: fontSize,
          color: AppColors.textPlaceholder,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        isMultiline ? SizedBox(height: multilineHeight, child: field) : field,
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(errorText!,
              style: AppTextStyles.label.copyWith(color: AppColors.error)),
        ],
      ],
    );
  }
}
