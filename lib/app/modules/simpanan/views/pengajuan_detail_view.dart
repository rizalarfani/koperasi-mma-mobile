import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/detail_section.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/process_tracker.dart';
import '../../../core/components/status_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/pengajuan_detail_controller.dart';
import '../models/pengajuan.dart';
import '../utils/pengajuan_process.dart';
import 'pengajuan_saya_view.dart' show statusOf;

/// Detail satu pengajuan: ringkasan datar di tengah (ikon, nominal, status),
/// lalu kartu proses dan rincian bergaris.
class PengajuanDetailView extends GetView<PengajuanDetailController> {
  const PengajuanDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isTarik = c.record.value is PengajuanTarik;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: PageHeader(
        title: isTarik ? 'Detail Penarikan' : 'Detail Setoran',
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: Obx(() {
          final item = c.record.value;
          final error = c.error.value;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              if (error != null) ...[
                ErrorRetryView(compact: true, message: error, onRetry: c.load),
                const SizedBox(height: 12),
              ],
              _Summary(item: item),
              const SizedBox(height: 24),
              DetailSection(
                title: 'Proses',
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 10),
                    child: ProcessTracker(steps: pengajuanProcessSteps(item)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DetailSection(title: 'Rincian', children: _rows(item)),
              if (c.cancelAction case final action?) ...[
                const SizedBox(height: 16),
                _ManageCard(action: action, onPressed: c.cancel),
              ],
            ],
          );
        }),
      ),
    );
  }

  /// Baris rincian, dipisah garis tipis. Baris kosong tidak ditampilkan.
  List<Widget> _rows(Pengajuan item) {
    final kategori = item.jenis?.kategori;
    final note = item.keterangan?.trim() ?? '';
    final rows = <Widget>[
      DetailRow(
        label: 'Jenis simpanan',
        value: item.jenis?.nama ?? item.jenisLabel,
      ),
      if (kategori != null) DetailRow(label: 'Kategori', value: kategori),
      if (item is PengajuanTarik) ...[
        DetailRow(
          label: 'Biaya admin',
          value: AppUtils.formatRupiah(item.biayaAdmin),
        ),
        DetailRow(
          label: 'Dipotong dari saldo',
          value: AppUtils.formatRupiah(item.totalDipotong),
          emphasize: true,
        ),
        DetailRow(
          label: 'Rekening tujuan',
          value: [item.namaBank, item.noRekening].nonNulls.isEmpty
              ? '-'
              : [item.namaBank, item.noRekening].nonNulls.join(' · '),
        ),
      ],
      if (item is PengajuanSetoran && item.jumlahDokumen > 0)
        DetailRow(label: 'Lampiran', value: '${item.jumlahDokumen} foto'),
      if (note.isNotEmpty) DetailRow(label: 'Keterangan', value: note),
      DetailRow(
        label: 'Tanggal pengajuan',
        value: AppUtils.formatDateTime(item.createdAt),
      ),
    ];
    return [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0) const DetailDivider(),
        row,
      ],
    ];
  }
}

/// Ringkasan di tengah: ikon jenis, label, nominal marun, dan chip status.
class _Summary extends StatelessWidget {
  const _Summary({required this.item});

  final Pengajuan item;

  @override
  Widget build(BuildContext context) {
    final isTarik = item is PengajuanTarik;
    final status = statusOf(item);
    final tone = BadgeTone.fromStatus(status);
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.alertBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            isTarik ? Icons.north_east_rounded : Icons.autorenew_rounded,
            size: 28,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isTarik ? 'Nominal diterima' : 'Setoran per bulan',
          textAlign: TextAlign.center,
          style: AppTextStyles.poppinsBody.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppUtils.formatRupiah(item.nominal),
            style: AppTextStyles.poppinsHeading.copyWith(
              color: AppColors.primary,
              fontSize: 30,
              height: 40 / 30,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: tone.background,
            borderRadius: BorderRadius.circular(8),
          ),
          // Latar chip sudah berwarna, jadi cukup teks (tanpa titik).
          child: Text(
            status ?? 'Tidak diketahui',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Aksi yang sulit dibatalkan (hentikan setoran / batalkan pengajuan): kecil
/// dan di akhir isi halaman, bukan tombol selebar layar yang menempel di bawah.
/// Ketukan hanya membuka lembar konfirmasi geser.
class _ManageCard extends StatelessWidget {
  const _ManageCard({required this.action, required this.onPressed});

  final CancelAction action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              action.sectionTitle,
              style: AppTextStyles.poppinsBodySemiBold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            action.sectionMessage,
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(
              action.isStop
                  ? Icons.stop_circle_outlined
                  : Icons.cancel_outlined,
              size: 20,
            ),
            label: Text(action.label),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
