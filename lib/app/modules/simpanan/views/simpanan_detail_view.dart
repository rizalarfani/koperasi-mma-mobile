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

const _roseBg = Color(0xFFFBF5F6);

/// Detail satu jenis simpanan beserta mutasi terbarunya.
class SimpananDetailView extends GetView<SimpananDetailController> {
  const SimpananDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final row = c.row;
    return Scaffold(
      backgroundColor: _roseBg,
      appBar: PageHeader(title: 'Simpanan ${row.kategori}'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            _Hero(controller: c),
            const SizedBox(height: 16),
            DetailSection(
              title: 'Informasi Simpanan',
              children: [
                DetailRow(label: 'Jenis simpanan', value: row.kategori),
                DetailRow(
                  label: 'Keterangan',
                  value: kategoriDescription(row.kategori),
                ),
                DetailRow(
                  label: 'Saldo saat ini',
                  value: AppUtils.formatRupiah(row.saldo),
                  emphasize: true,
                ),
                DetailRow(
                  label: 'Porsi dari total',
                  value: '${(c.share * 100).round()}%',
                ),
                DetailRow(
                  label: 'Dapat ditarik',
                  value: c.canWithdraw
                      ? 'Ya'
                      : 'Tidak, selama masih anggota aktif',
                ),
                DetailRow(
                  label: 'Tercatat sejak',
                  value: AppUtils.formatDate(row.createdAt),
                ),
                DetailRow(
                  label: 'Terakhir diperbarui',
                  value: AppUtils.formatDateTime(row.updatedAt),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                'Mutasi terbaru',
                style: AppTextStyles.poppinsBodySemiBold,
              ),
            ),
            const SizedBox(height: 12),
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

class _Hero extends StatelessWidget {
  const _Hero({required this.controller});
  final SimpananDetailController controller;

  @override
  Widget build(BuildContext context) {
    final row = controller.row;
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
              Icon(kategoriIcon(row.kategori), color: Colors.white70),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Saldo Simpanan ${row.kategori}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.poppinsBody.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppUtils.formatRupiah(row.saldo),
              style: AppTextStyles.poppinsHeading.copyWith(
                color: Colors.white,
                fontSize: 30,
                height: 40 / 30,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: controller.share,
              minHeight: 6,
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(controller.share * 100).round()}% dari total saldo',
            style: AppTextStyles.poppinsCaption.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
