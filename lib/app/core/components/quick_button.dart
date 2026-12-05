import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

class QuickButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed; // null → tombol nonaktif
  final Color backgroundColor;
  final Color foregroundColor;
  final double borderRadius;

  const QuickButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor = AppColors.surface,
    this.foregroundColor = AppColors.primary,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor, // Default: putih
          foregroundColor: foregroundColor, // Default: merah marun
          disabledBackgroundColor: AppColors.disabledFill,
          disabledForegroundColor: AppColors.disabledText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          elevation: 0, // Dibuat flat sesuai desain modern
        ),
        child: Text(
          text,
          style: AppTextStyles.button.copyWith(
            color: onPressed == null ? AppColors.disabledText : foregroundColor,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
