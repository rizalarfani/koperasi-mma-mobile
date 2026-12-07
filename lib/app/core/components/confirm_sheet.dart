import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import 'quick_button.dart';
import 'sheet_close_button.dart';

/// Lembar konfirmasi sebelum aksi ber-PIN: angka utama, ringkasan, catatan,
/// isian tambahan, lalu tombol yang membuka layar PIN (modul `pin_entry`).
/// PIN tidak diketik di lembar ini.
class ConfirmSheet extends StatelessWidget {
  const ConfirmSheet({
    super.key,
    required this.title,
    required this.rows,
    required this.onContinue,
    this.highlight,
    this.note,
    this.children = const [],
    this.continueLabel = 'Lanjutkan',
  });

  final String title;

  /// Angka utama yang tampil besar di atas ringkasan: (label, nilai).
  final (String, String)? highlight;

  /// Pasangan label–nilai lain yang akan dikirim.
  final List<(String, String)> rows;

  /// Catatan singkat di bawah ringkasan (mis. "berlaku setelah disetujui").
  final String? note;

  /// Isian tambahan di bawah ringkasan (mis. tujuan pinjaman, foto).
  final List<Widget> children;

  final String continueLabel;
  final VoidCallback onContinue;

  static Future<void> show(Widget sheet) async {
    await Get.bottomSheet(
      sheet,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBarrier,
    );
  }

  @override
  Widget build(BuildContext context) {
    final highlight = this.highlight;
    final note = this.note;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTextStyles.poppinsHeading3.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  SheetCloseButton(onPressed: Get.back),
                ],
              ),
              if (highlight != null) ...[
                const SizedBox(height: 12),
                Text(
                  highlight.$1,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.poppinsBody.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    highlight.$2,
                    style: AppTextStyles.poppinsHeading.copyWith(
                      fontSize: 28,
                      height: 36 / 28,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _Rows(rows: rows),
              if (note != null) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        note,
                        style: AppTextStyles.poppinsCaption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (children.isNotEmpty) const SizedBox(height: 20),
              ...children,
              const SizedBox(height: 24),
              QuickButton(
                text: continueLabel,
                onPressed: onContinue,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                borderRadius: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ringkasan bergaris: label di kiri, nilai rata kanan (teks 14px).
class _Rows extends StatelessWidget {
  const _Rows({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.listDivider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.poppinsBody.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: AppTextStyles.poppinsBodyMedium.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
