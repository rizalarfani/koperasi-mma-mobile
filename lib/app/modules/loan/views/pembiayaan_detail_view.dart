import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/detail_section.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/process_tracker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/pembiayaan_detail_controller.dart';
import '../models/pembiayaan_record.dart';
import '../utils/loan_process.dart';
import 'widgets/loan_detail_widgets.dart';

/// Detail kredit barang. Tab Ringkasan: proses, barang, rincian harga,
/// pembayaran, dokumen. Tab Jadwal: angsuran.
class PembiayaanDetailView extends GetView<PembiayaanDetailController> {
  const PembiayaanDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface, // putih, seragam dengan halaman lain
      appBar: const PageHeader(title: 'Detail Kredit Barang'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: Obx(() {
          final r = c.record.value;
          final loan = r.loan;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              LoanHero(record: loan, title: r.title),
              const SizedBox(height: 16),
              LoanDetailTabs(
                summary: [
                  DetailSection(
                    title: 'Proses',
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 10),
                        child: ProcessTracker(
                          steps: loanProcessSteps(
                            loan,
                            paymentNote: r.paymentNote,
                            paidTitle: 'Kredit lunas',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._goods(r),
                  DetailSection(
                    title: 'Pembayaran',
                    children: [
                      DetailRow(
                        label: 'Tenor',
                        value: loan.tenorBulan == null
                            ? '-'
                            : '${loan.tenorBulan} bulan',
                      ),
                      DetailRow(
                        label: 'Angsuran per bulan',
                        value: AppUtils.formatRupiah(loan.angsuranPerBulan),
                        emphasize: true,
                      ),
                      DetailRow(label: 'Cara bayar', value: r.caraBayar),
                      DetailRow(
                        label: 'Tanggal pengajuan',
                        value: AppUtils.formatDateTime(loan.submittedAt),
                      ),
                      DetailRow(
                        label: 'ID pengajuan',
                        value: AppUtils.orDash(r.uuid),
                      ),
                    ],
                  ),
                  if (loan.dokumen.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DetailSection(
                      title: 'Dokumen Pendukung',
                      children: [
                        for (final d in loan.dokumen) LoanDocumentRow(doc: d),
                      ],
                    ),
                  ],
                ],
                schedule: InstallmentSchedule(
                  record: loan,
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

  /// Bagian barang dan harga; tidak ada bila server tidak mengirimnya.
  List<Widget> _goods(PembiayaanRecord r) {
    final d = r.barang;
    if (d == null) return const [];
    bool positive(double? v) => v != null && v > 0;
    return [
      DetailSection(
        title: 'Barang',
        children: [
          DetailRow(label: 'Jenis', value: AppUtils.orDash(d.jenisBarang)),
          DetailRow(label: 'Merek', value: AppUtils.orDash(d.merk)),
          DetailRow(label: 'Tipe', value: AppUtils.orDash(d.tipeModel)),
          if (d.namaDealer != null)
            DetailRow(label: 'Toko', value: d.namaDealer!),
          if (d.namaPenjual != null)
            DetailRow(label: 'Penjual', value: d.namaPenjual!),
        ],
      ),
      const SizedBox(height: 12),
      DetailSection(
        title: 'Rincian Harga',
        children: [
          DetailRow(
            label: 'Harga barang',
            value: AppUtils.formatRupiah(d.hargaAsli),
          ),
          DetailRow(
            label: 'Margin koperasi',
            value: AppUtils.formatRupiah(d.nominalMargin),
          ),
          DetailRow(
            label: 'Harga jual koperasi',
            value: AppUtils.formatRupiah(d.hargaJualKoperasi),
          ),
          DetailRow(
            label: 'Uang muka',
            value: AppUtils.formatRupiah(d.uangMuka),
          ),
          if (positive(d.biayaAdministrasi))
            DetailRow(
              label: 'Biaya administrasi',
              value: AppUtils.formatRupiah(d.biayaAdministrasi),
            ),
          if (positive(d.admPickup))
            DetailRow(
              label: 'Biaya pick up',
              value: AppUtils.formatRupiah(d.admPickup),
            ),
          const DetailDivider(),
          DetailRow(
            label: 'Yang dibiayai',
            value: AppUtils.formatRupiah(d.nilaiPembiayaan),
            emphasize: true,
          ),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }
}
