import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/components/custom_text_field.dart';
import '../../../../core/components/photo_attachments.dart';
import '../../../../core/components/pin_confirm_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../routes/app_pages.dart';
import '../../controllers/loan_apply_controller.dart';

/// Lembar "Konfirmasi pengajuan": ringkasan, tujuan, foto pendukung, PIN.
class LoanApplySheet extends StatelessWidget {
  const LoanApplySheet({super.key, required this.controller});

  final LoanApplyController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final sim = c.simulation!;
    return PinConfirmSheet(
      title: 'Konfirmasi pengajuan',
      rows: [
        ('Produk', sim.product.name),
        ('Jumlah pinjaman', AppUtils.formatRupiah(sim.principal)),
        ('Tenor', '${sim.tenorMonths} bulan'),
        ('Angsuran per bulan', AppUtils.formatRupiah(sim.monthlyInstallment)),
        ('Dana diterima', AppUtils.formatRupiah(sim.netDisbursed)),
      ],
      pinController: c.pinC,
      pinError: c.pinError,
      onPinChanged: c.onPinChanged,
      openPinSetup: () async => await Get.toNamed(AppRoutes.transactionPin),
      submitLabel: 'Kirim Pengajuan',
      onSubmit: c.submit,
      children: [
        Obx(
          () => CustomTextField(
            label: 'Tujuan pinjaman (opsional)',
            hint: 'Mis. modal usaha',
            controller: c.purposeC,
            multilineHeight: 84,
            onChanged: c.onPurposeChanged,
            errorText: c.purposeError.value,
          ),
        ),
        const SizedBox(height: 20),
        Text('Foto pendukung (opsional)', style: AppTextStyles.label),
        const SizedBox(height: 4),
        Text(
          'Maksimal 5 foto JPG/PNG, masing-masing 10 MB.',
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        PhotoAttachments(
          photos: c.photos,
          onAdd: c.addPhoto,
          onRemove: c.removePhoto,
        ),
      ],
    );
  }
}
