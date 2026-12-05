import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Dialog konfirmasi aksi yang tidak bisa dibatalkan. [message] menyebut
/// akibatnya; [confirmLabel] berupa kata kerja (bukan "Ya").
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = 'Kembali',
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;

  /// `true` hanya bila pengguna menekan tombol konfirmasi.
  Future<bool> show() async => await Get.dialog<bool>(this) == true;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(title, style: AppTextStyles.poppinsBodyLarge),
      content: Text(message, style: AppTextStyles.poppinsBody),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
