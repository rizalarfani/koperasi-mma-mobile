import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/detail_section.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/process_tracker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/loan_detail_controller.dart';
import '../utils/loan_process.dart';
import 'widgets/loan_detail_widgets.dart';

/// Detail pinjaman lengkap. Di bawah hero ada dua tab: Ringkasan (proses,
/// rincian dana, produk, pengajuan, dokumen) dan Jadwal angsuran.
class LoanDetailView extends GetView<LoanDetailController> {
  const LoanDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface, // putih, seragam dengan halaman lain
      appBar: const PageHeader(title: 'Detail Pinjaman'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: Obx(() {
          final r = c.record.value;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              LoanHero(record: r),
              const SizedBox(height: 16),
              LoanDetailTabs(
                summary: [
                  DetailSection(
                    title: 'Proses',
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 10),
                        child: ProcessTracker(steps: loanProcessSteps(r)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DetailSection(
                    title: 'Rincian Dana',
                    children: [
                      DetailRow(
                        label: 'Nominal pinjaman',
                        value: AppUtils.formatRupiah(r.nominalPinjaman),
                      ),
                      DetailRow(
                        label: 'Biaya admin',
                        value: r.biayaAdmin == null
                            ? '-'
                            : '- ${AppUtils.formatRupiah(r.biayaAdmin)}',
                      ),
                      const DetailDivider(),
                      DetailRow(
                        label: 'Dana diterima',
                        value: AppUtils.formatRupiah(r.danaDiterima),
                        emphasize: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DetailSection(
                    title: 'Pembayaran',
                    children: [
                      DetailRow(
                        label: 'Tenor',
                        value: r.tenorBulan == null
                            ? '-'
                            : '${r.tenorBulan} bulan',
                      ),
                      DetailRow(
                        label: 'Angsuran per bulan',
                        value: AppUtils.formatRupiah(r.angsuranPerBulan),
                      ),
                      const DetailDivider(),
                      DetailRow(
                        label: 'Total bayar',
                        value: AppUtils.formatRupiah(r.totalBayar),
                        emphasize: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DetailSection(
                    title: 'Produk Pinjaman',
                    children: [
                      DetailRow(
                        label: 'Produk',
                        value: AppUtils.orDash(r.produk?.namaProduk),
                      ),
                      DetailRow(
                        label: 'Metode bunga',
                        value: AppUtils.orDash(r.produk?.tipeBunga),
                      ),
                      DetailRow(
                        label: 'Suku bunga',
                        value: r.produk?.sukuBungaTahunan == null
                            ? '-'
                            : '${_pct(r.produk!.sukuBungaTahunan!)} / tahun',
                      ),
                      DetailRow(
                        label: 'Biaya admin',
                        value: r.produk?.persenBiayaAdmin == null
                            ? '-'
                            : _pct(r.produk!.persenBiayaAdmin!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DetailSection(
                    title: 'Pengajuan',
                    children: [
                      DetailRow(
                        label: 'Status',
                        value: AppUtils.orDash(r.statusPengajuan),
                      ),
                      DetailRow(
                        label: 'Tujuan pinjaman',
                        value: AppUtils.orDash(r.tujuanPinjaman),
                      ),
                      DetailRow(
                        label: 'Kategori',
                        value: AppUtils.orDash(r.kategoriPengajuan),
                      ),
                      DetailRow(
                        label: 'Tanggal pengajuan',
                        value: AppUtils.formatDateTime(r.submittedAt),
                      ),
                      DetailRow(
                        label: 'Terakhir diperbarui',
                        value: AppUtils.formatDateTime(r.updatedAt),
                      ),
                      DetailRow(
                        label: 'ID pengajuan',
                        value: AppUtils.orDash(r.uuid),
                      ),
                    ],
                  ),
                  if (r.dokumen.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DetailSection(
                      title: 'Dokumen Pendukung',
                      children: [
                        for (final d in r.dokumen) LoanDocumentRow(doc: d),
                      ],
                    ),
                  ],
                ],
                schedule: InstallmentSchedule(
                  record: r,
                  isLoading: c.isLoading.value,
                  error: c.error.value,
                  onRetry: c.load,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

String _pct(double v) {
  final s = v == v.roundToDouble() ? v.round().toString() : v.toString();
  return '${s.replaceAll('.', ',')}%';
}
