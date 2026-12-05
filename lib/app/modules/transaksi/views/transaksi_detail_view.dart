import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/detail_section.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/status_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../models/transaksi_item.dart';
import 'widgets/transaksi_row.dart';

const _roseBg = Color(0xFFFBF5F6);

/// Detail satu transaksi (argumen: [TransaksiItem]).
class TransaksiDetailView extends StatelessWidget {
  const TransaksiDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final item = args is TransaksiItem ? args : null;
    return Scaffold(
      backgroundColor: _roseBg,
      appBar: const PageHeader(title: 'Detail Transaksi'),
      body: item == null
          ? const Center(child: Text('Transaksi tidak ditemukan'))
          : _Content(item: item),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.item});
  final TransaksiItem item;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        children: [
          _Hero(item: item),
          const SizedBox(height: 16),
          if (item.kind == TransaksiKind.angsuran)
            ..._angsuranSections()
          else
            ..._simpananSections(),
          if (item.loan != null) ...[
            const SizedBox(height: 16),
            QuickButton(
              text: item.pembiayaan == null
                  ? 'Lihat Detail Pinjaman'
                  : 'Lihat Detail Kredit Barang',
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => item.pembiayaan == null
                  ? Get.toNamed(AppRoutes.loanDetail, arguments: item.loan)
                  : Get.toNamed(
                      AppRoutes.pembiayaanDetail,
                      arguments: item.pembiayaan,
                    ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _simpananSections() {
    final t = item.simpanan;
    return [
      DetailSection(
        title: 'Rincian Transaksi',
        children: [
          DetailRow(label: 'Jenis transaksi', value: item.kind.label),
          DetailRow(
            label: 'Jenis simpanan',
            value: AppUtils.orDash(t?.jenisSimpanan),
          ),
          DetailRow(
            label: 'Nama simpanan',
            value: AppUtils.orDash(t?.namaSimpanan),
          ),
          DetailRow(
            label: 'Metode pembayaran',
            value: AppUtils.orDash(t?.metodePembayaran),
          ),
          DetailRow(
            label: 'Nominal',
            value: AppUtils.formatRupiah(item.nominal),
            emphasize: true,
          ),
        ],
      ),
      const SizedBox(height: 12),
      DetailSection(
        title: 'Waktu & Referensi',
        children: [
          DetailRow(
            label: 'Tanggal transaksi',
            value: AppUtils.formatDateTime(t?.createdAt),
          ),
          DetailRow(
            label: 'Terakhir diperbarui',
            value: AppUtils.formatDateTime(t?.updatedAt),
          ),
          DetailRow(label: 'ID transaksi', value: AppUtils.orDash(t?.uuid)),
        ],
      ),
    ];
  }

  List<Widget> _angsuranSections() {
    final a = item.installment;
    final loan = item.loan;
    return [
      DetailSection(
        title: 'Rincian Angsuran',
        children: [
          DetailRow(
            label: item.pembiayaan == null ? 'Pinjaman' : 'Barang',
            value: item.pembiayaan?.title ?? loan?.title ?? '-',
          ),
          DetailRow(
            label: 'Angsuran ke',
            value:
                '${a?.bulanKe ?? '-'}${loan?.tenorBulan == null ? '' : ' dari ${loan!.tenorBulan}'}',
          ),
          DetailRow(
            label: 'Pokok',
            value: AppUtils.formatRupiah(a?.nominalPokok),
          ),
          DetailRow(
            label: 'Bunga',
            value: AppUtils.formatRupiah(a?.nominalBunga),
          ),
          DetailRow(
            label: 'Total angsuran',
            value: AppUtils.formatRupiah(a?.totalAngsuran),
            emphasize: true,
          ),
        ],
      ),
      const SizedBox(height: 12),
      DetailSection(
        title: 'Waktu & Referensi',
        children: [
          DetailRow(
            label: 'Jatuh tempo',
            value: AppUtils.formatDate(a?.tanggalJatuhTempo),
          ),
          DetailRow(
            label: 'Tanggal bayar',
            value: AppUtils.formatDateTime(a?.tanggalBayar),
          ),
          DetailRow(
            label: 'Status',
            value: AppUtils.orDash(a?.statusPembayaran),
          ),
          DetailRow(label: 'ID angsuran', value: AppUtils.orDash(a?.uuid)),
        ],
      ),
    ];
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.item});
  final TransaksiItem item;

  @override
  Widget build(BuildContext context) {
    final amount = item.nominal == null
        ? '-'
        : '${item.sign} ${AppUtils.formatRupiah(item.nominal)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.kind.tintBackground,
            ),
            child: Icon(item.kind.icon, size: 28, color: item.kind.tint),
          ),
          const SizedBox(height: 12),
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.poppinsBodySemiBold,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: AppTextStyles.poppinsHeading.copyWith(
                color: item.isSuccess ? item.kind.tint : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          StatusBadge.fromStatus(item.status ?? 'Berhasil'),
          const SizedBox(height: 8),
          Text(
            AppUtils.formatDateTime(item.date),
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
