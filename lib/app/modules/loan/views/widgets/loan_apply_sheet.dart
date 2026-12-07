import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/components/custom_text_field.dart';
import '../../../../core/components/photo_attachments.dart';
import '../../../../core/components/confirm_sheet.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/app_utils.dart';
import '../../controllers/loan_apply_controller.dart';

/// Lembar "Konfirmasi pengajuan": ringkasan, tujuan, foto pendukung, lalu
/// layar PIN.
class LoanApplySheet extends StatelessWidget {
  const LoanApplySheet({super.key, required this.controller});

  final LoanApplyController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final sim = c.simulation!;
    return ConfirmSheet(
      title: 'Konfirmasi pengajuan',
      highlight: ('Jumlah pinjaman', AppUtils.formatRupiah(sim.principal)),
      rows: [
        ('Produk', sim.product.name),
        ('Tenor', '${sim.tenorMonths} bulan'),
        ('Angsuran per bulan', AppUtils.formatRupiah(sim.monthlyInstallment)),
        ('Dana diterima', AppUtils.formatRupiah(sim.netDisbursed)),
      ],
      onContinue: c.confirm,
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
        const SizedBox(height: 8),
        PhotoAttachments(
          photos: c.photos,
          onAdd: c.addPhoto,
          onRemove: c.removePhoto,
        ),
      ],
    );
  }
}
