import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import 'custom_text_field.dart';
import 'quick_button.dart';
import 'sheet_close_button.dart';

/// Lembar konfirmasi sebelum mengirim pengajuan: ringkasan angka, isian
/// tambahan, lalu PIN transaksi. Dipakai semua alur yang butuh PIN.
class PinConfirmSheet extends StatelessWidget {
  const PinConfirmSheet({
    super.key,
    required this.title,
    required this.rows,
    required this.pinController,
    required this.pinError,
    required this.onPinChanged,
    required this.submitLabel,
    required this.onSubmit,
    required this.openPinSetup,
    this.note,
    this.children = const [],
  });

  final String title;

  /// Pasangan label–nilai yang akan dikirim.
  final List<(String, String)> rows;

  /// Catatan singkat di bawah ringkasan (mis. "biaya dapat berubah").
  final String? note;

  /// Isian tambahan di antara ringkasan dan PIN.
  final List<Widget> children;

  final TextEditingController pinController;
  final RxnString pinError;
  final ValueChanged<String> onPinChanged;
  final String submitLabel;
  final VoidCallback onSubmit;

  /// Membuka layar atur PIN; hasil `true` berarti PIN sudah tersimpan.
  /// Lembar tetap terbuka sehingga isian tidak hilang.
  final Future<Object?> Function() openPinSetup;

  /// Pesan server bila anggota belum punya PIN.
  static const pinNotSetMarker = 'PIN belum diatur';

  static Future<void> show(Widget sheet) async {
    await Get.bottomSheet(
      sheet,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBarrier,
    );
  }

  Future<void> _setupPin() async {
    final done = await openPinSetup();
    if (done == true) pinError.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 8),
              SummaryBox(rows: rows),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note!,
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (children.isNotEmpty) const SizedBox(height: 20),
              ...children,
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'PIN transaksi',
                  hint: 'Masukkan ${AppConstants.pinLength} digit PIN',
                  controller: pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(AppConstants.pinLength),
                  ],
                  onChanged: onPinChanged,
                  errorText: pinError.value,
                ),
              ),
              Obx(
                () => (pinError.value?.contains(pinNotSetMarker) ?? false)
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _setupPin,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text('Atur PIN'),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 24),
              QuickButton(
                text: submitLabel,
                onPressed: onSubmit,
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

/// Kotak ringkasan label–nilai (nilai rata kanan).
class SummaryBox extends StatelessWidget {
  const SummaryBox({super.key, required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Column(
        children: [
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.poppinsCaption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: AppTextStyles.poppinsCaption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
