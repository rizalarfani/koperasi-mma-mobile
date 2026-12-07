import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/detail_section.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../transaksi/views/widgets/transaksi_row.dart';
import '../controllers/simpanan_detail_controller.dart';
import 'simpanan_view.dart';

/// Detail satu jenis simpanan: ringkasan saldo di tengah (tanpa kartu),
/// kartu informasi bergaris, lalu mutasi terbaru jenis itu.
class SimpananDetailView extends GetView<SimpananDetailController> {
  const SimpananDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final row = c.row;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: PageHeader(title: 'Simpanan ${row.kategori}'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            _Summary(controller: c),
            const SizedBox(height: 24),
            DetailSection(
              title: 'Informasi Simpanan',
              children: [
                DetailRow(
                  label: 'Keterangan',
                  value: kategoriDescription(row.kategori),
                ),
                const DetailDivider(),
                DetailRow(
                  label: 'Dapat ditarik',
                  value: c.canWithdraw
                      ? 'Ya'
                      : 'Tidak, selama masih anggota aktif',
                ),
                const DetailDivider(),
                DetailRow(
                  label: 'Tercatat sejak',
                  value: AppUtils.formatDate(row.createdAt),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Mutasi terbaru',
                      style: AppTextStyles.poppinsBodySemiBold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.transaksi),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.only(left: 12, right: 4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Lihat semua'),
                      Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
                ),
              ],
            ),
            Obx(() => _mutasi(c)),
          ],
        ),
      ),
    );
  }

  Widget _mutasi(SimpananDetailController c) {
    final list = c.mutasi.toList();
    if (list.isEmpty) {
      if (c.isLoading.value) {
        return const AppShimmer(child: ShimmerList(itemCount: 3));
      }
      final error = c.error.value;
      if (error != null) {
        return ErrorRetryView(compact: true, message: error, onRetry: c.load);
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Belum ada mutasi untuk simpanan ini.',
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }
    // Kartu yang sama dengan tab Transaksi agar tampilannya seragam.
    return Column(
      children: [
        for (final item in list) ...[
          TransaksiRow(
            item: item,
            onTap: () =>
                Get.toNamed(AppRoutes.transaksiDetail, arguments: item),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Ringkasan di tengah: ikon jenis, label, nominal marun, dan chip porsi.
class _Summary extends StatelessWidget {
  const _Summary({required this.controller});
  final SimpananDetailController controller;

  @override
  Widget build(BuildContext context) {
    final row = controller.row;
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
            kategoriIcon(row.kategori),
            size: 28,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Saldo Simpanan ${row.kategori}',
          textAlign: TextAlign.center,
          style: AppTextStyles.poppinsBody.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppUtils.formatRupiah(row.saldo),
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
            color: AppColors.alertBackground,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${(controller.share * 100).round()}% dari total saldo',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
