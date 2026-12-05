import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/bottom_action_bar.dart';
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

/// Detail satu pengajuan: satu angka utama, proses, lalu rincian.
class PengajuanDetailView extends GetView<PengajuanDetailController> {
  const PengajuanDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isTarik = c.record.value is PengajuanTarik;
    return Scaffold(
      backgroundColor: AppColors.pageTint,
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
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              if (error != null) ...[
                ErrorRetryView(compact: true, message: error, onRetry: c.load),
                const SizedBox(height: 12),
              ],
              _Headline(item: item),
              const SizedBox(height: 16),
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
            ],
          );
        }),
      ),
      bottomNavigationBar: Obx(() {
        final action = c.cancelAction;
        if (action == null) return const SizedBox.shrink();
        return BottomActionBar(
          child: OutlinedButton(
            onPressed: c.cancel,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(action.label),
          ),
        );
      }),
    );
  }

  List<Widget> _rows(Pengajuan item) => [
    DetailRow(label: 'Jenis simpanan', value: item.jenisLabel),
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
    if (item is PengajuanSetoran) ...[
      DetailRow(label: 'Lampiran', value: '${item.jumlahDokumen} foto'),
      if (item.keterangan != null)
        DetailRow(label: 'Keterangan', value: item.keterangan!),
    ],
    DetailRow(
      label: 'Tanggal pengajuan',
      value: AppUtils.formatDateTime(item.createdAt),
    ),
    DetailRow(label: 'ID pengajuan', value: AppUtils.orDash(item.uuid)),
  ];
}

class _Headline extends StatelessWidget {
  const _Headline({required this.item});

  final Pengajuan item;

  @override
  Widget build(BuildContext context) {
    final soft = AppTextStyles.poppinsCaption.copyWith(color: Colors.white70);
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
          Row(
            children: [
              Expanded(
                child: Text(
                  item is PengajuanTarik
                      ? 'Nominal diterima'
                      : 'Setoran per bulan',
                  style: AppTextStyles.poppinsBody.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: StatusBadge(
                  onDark: true,
                  label: statusOf(item) ?? 'Tidak diketahui',
                  tone: BadgeTone.fromStatus(statusOf(item)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppUtils.formatRupiah(item.nominal),
              style: AppTextStyles.poppinsHeading.copyWith(
                color: Colors.white,
                fontSize: 30,
                height: 40 / 30,
              ),
            ),
          ),
          Text(item.jenisLabel, style: soft),
        ],
      ),
    );
  }
}
