import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/loan_apply_controller.dart';
import '../models/loan_simulation.dart';

const _roseBg = Color(0xFFFBF5F6);

/// Hasil simulasi pinjaman. Menerima [LoanSimulation] lewat `Get.arguments`.
class LoanResultView extends StatelessWidget {
  const LoanResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final r = Get.arguments;
    if (r is! LoanSimulation) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: const PageHeader(title: 'Hasil Simulasi'),
        body: Center(
          child: Text(
            'Hasil simulasi tidak ditemukan',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PageHeader(title: 'Hasil Simulasi'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan pinjamanmu',
              style: AppTextStyles.poppinsHeading3.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _InstallmentCard(result: r),
            const SizedBox(height: 16),
            _Breakdown(result: r),
            const SizedBox(height: 16),
            const _Note(),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                // Membuka lembar konfirmasi (tujuan, foto, PIN).
                onPressed: Get.find<LoanApplyController>().openSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                // FittedBox: pada layar sempit / teks besar label mengecil,
                // tidak overflow.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ajukan Pinjaman',
                        style: AppTextStyles.button.copyWith(fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            // Aksi sekunder dibuat ringan (tanpa bingkai) agar tidak
            // bersaing dengan tombol utama; tetap setinggi 48.
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton.icon(
                onPressed: Get.back,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(
                  'Ubah Simulasi',
                  style: AppTextStyles.button.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstallmentCard extends StatelessWidget {
  const _InstallmentCard({required this.result});
  final LoanSimulation result;

  @override
  Widget build(BuildContext context) {
    final p = result.product;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Angsuran per bulan',
            style: AppTextStyles.poppinsBodyMedium.copyWith(
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppUtils.formatRupiah(result.monthlyInstallment),
              style: AppTextStyles.poppinsHeading.copyWith(
                color: Colors.white,
                fontSize: 28,
                height: 36 / 28,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill('${p.name} (${p.interestType.shortLabel})'),
              _Pill('${result.tenorMonths} Bulan'),
              _Pill('${_pct(p.annualRatePercent)} / tahun'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: AppTextStyles.poppinsCaption.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Rincian selalu terbuka, dua bagian seperti nota: apa yang masuk ke
/// rekening (pencairan) dan apa yang dibayar kembali (pembayaran). Tiap bagian
/// ditutup baris total yang disorot.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.result});
  final LoanSimulation result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineForm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(Icons.south_west_rounded, 'Pencairan'),
          const SizedBox(height: 8),
          _Line('Plafon pinjaman', AppUtils.formatRupiah(r.principal)),
          _Line(
            'Biaya admin (${_pct(r.product.adminFeePercent)})',
            '- ${AppUtils.formatRupiah(r.adminFee)}',
          ),
          const SizedBox(height: 4),
          _Total('Dana diterima', r.netDisbursed),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: AppColors.listDivider),
          ),
          const _SectionTitle(Icons.north_east_rounded, 'Pembayaran'),
          const SizedBox(height: 8),
          _Line(
            'Angsuran',
            '${AppUtils.formatRupiah(r.monthlyInstallment)} × ${r.tenorMonths}',
          ),
          _Line('Total bunga', AppUtils.formatRupiah(r.totalInterest)),
          _Line(
            'Potong gaji pertama',
            AppUtils.formatRupiah(r.payrollDeduction),
          ),
          const SizedBox(height: 4),
          _Total('Total bayar', r.totalPayment),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.alertBackground,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Text(text, style: AppTextStyles.poppinsBodySemiBold),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Text(
              label,
              style: AppTextStyles.poppinsBody.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.poppinsBodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris total bagian: latar rose, angka marun yang besar.
class _Total extends StatelessWidget {
  const _Total(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _roseBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: AppTextStyles.poppinsBodySemiBold),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                AppUtils.formatRupiah(amount),
                style: AppTextStyles.poppinsBodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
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

class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    return Row(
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
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Ini simulasi. Besaran akhir mengikuti persetujuan koperasi.',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

String _pct(double v) =>
    '${v == v.roundToDouble() ? v.round() : v.toString().replaceAll('.', ',')}%';
