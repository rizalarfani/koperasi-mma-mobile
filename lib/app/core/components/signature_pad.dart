import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import 'dashed_border_box.dart';

/// Area tanda tangan digital: kotak putus-putus yang bisa digambar, plus
/// tombol "Hapus" (muncul hanya jika sudah ada coretan).
class SignaturePad extends StatelessWidget {
  final String label;
  final SignatureController controller;
  final bool hasSignature;
  final VoidCallback onClear;

  const SignaturePad({
    super.key,
    required this.controller,
    required this.hasSignature,
    required this.onClear,
    this.label = 'Tanda Tangan Digital',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 12),
        DashedBorderBox(
          height: 166,
          fill: AppColors.surface,
          child: Stack(
            children: [
              if (!hasSignature)
                Center(
                  child: Text(
                    'Tanda tangan di sini',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Signature(
                  controller: controller,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: Visibility(
            visible: hasSignature,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: GestureDetector(
              onTap: onClear,
              child: Container(
                width: 76,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.error),
                ),
                child: Text(
                  'Hapus',
                  style: AppTextStyles.label.copyWith(color: AppColors.error),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
