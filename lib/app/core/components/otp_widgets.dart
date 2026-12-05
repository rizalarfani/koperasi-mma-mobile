import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// "Kode kadaluarsa dalam 04:35". [text] dibaca di dalam Obx, jadi boleh
/// mengakses nilai reaktif.
class OtpCountdown extends StatelessWidget {
  final String Function() text;

  const OtpCountdown({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.access_time, size: 16, color: AppColors.primary),
          const SizedBox(width: 4),
          Obx(
            () => Text.rich(
              TextSpan(
                text: 'Kode kadaluarsa dalam',
                style: AppTextStyles.poppinsCaption,
                children: [
                  TextSpan(
                    text: ' ${text()}',
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Tidak menerima kode? Kirim ulang".
class OtpResend extends StatelessWidget {
  final VoidCallback onTap;

  const OtpResend({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Text('Tidak menerima kode?', style: AppTextStyles.poppinsBody),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: onTap,
              child: Text(
                'Kirim ulang',
                style: AppTextStyles.poppinsBodySemiBold.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
