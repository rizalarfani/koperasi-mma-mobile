import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import 'quick_button.dart';
import 'slide_to_confirm.dart';

/// Lembar konfirmasi untuk aksi yang sulit dibatalkan (menghentikan setoran,
/// membatalkan pengajuan). Akibatnya dijelaskan lebih dulu; pilihan aman
/// berupa tombol besar, sedangkan aksinya sendiri hanya bisa dilakukan lewat
/// geseran penuh ([SlideToConfirm]).
class SlideConfirmSheet extends StatelessWidget {
  const SlideConfirmSheet({
    super.key,
    required this.title,
    required this.consequences,
    required this.keepLabel,
    required this.slideLabel,
    this.subtitle,
  });

  final String title;

  /// Satu baris per akibat.
  final List<String> consequences;

  /// Tombol aman (tidak melakukan apa-apa), mis. "Tetap lanjutkan setoran".
  final String keepLabel;

  /// Teks pada jalur geser, mis. "Geser untuk menghentikan".
  final String slideLabel;

  final String? subtitle;

  /// `true` hanya bila geseran selesai. Tombol aman, menutup lembar, atau
  /// mengetuk area gelap → `false`.
  Future<bool> show() async {
    final result = await Get.bottomSheet<bool>(
      this,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBarrier,
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineForm,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.poppinsHeading3.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.poppinsBody.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              for (final line in consequences)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 7, right: 10),
                        child: Icon(
                          Icons.circle,
                          size: 6,
                          color: AppColors.primary,
                        ),
                      ),
                      Expanded(
                        child: Text(line, style: AppTextStyles.poppinsBody),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              QuickButton(
                text: keepLabel,
                onPressed: () => Get.back(result: false),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                borderRadius: 10,
              ),
              const SizedBox(height: 12),
              SlideToConfirm(
                label: slideLabel,
                onConfirmed: () => Get.back(result: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
