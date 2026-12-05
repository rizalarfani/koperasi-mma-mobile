import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/filter_chip_bar.dart';
import '../../../core/components/tab_page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../controllers/transaksi_controller.dart';
import '../models/transaksi_item.dart';
import 'widgets/transaksi_row.dart';

const _roseBg = Color(0xFFFBF5F6);

/// Tab Transaksi: mutasi simpanan dan angsuran pinjaman dalam satu garis
/// waktu, dikelompokkan per bulan.
class TransaksiView extends GetView<TransaksiController> {
  const TransaksiView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: _roseBg,
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => c.load(refresh: true),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 240) c.loadMore();
            return false;
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                child: TabPageHeader(
                  title: 'Transaksi',
                  child: Text(
                    'Setoran, penarikan, dan angsuran pinjamanmu.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Obx(
                    () => FilterChipBar(
                      labels: [for (final f in TransaksiFilter.values) f.label],
                      selectedIndex: c.filter.value.index,
                      onSelected: (i) => c.setFilter(TransaksiFilter.values[i]),
                    ),
                  ),
                ),
              ),
              Obx(() => _body(c)),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(TransaksiController c) {
    final list = c.items;
    if (c.isLoading.value && list.isEmpty) {
      return const SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
        sliver: SliverToBoxAdapter(
          child: AppShimmer(child: ShimmerList(itemCount: 6)),
        ),
      );
    }
    final error = c.error.value;
    if (error != null && list.isEmpty) {
      return SliverToBoxAdapter(
        child: ErrorRetryView(message: error, onRetry: c.load),
      );
    }
    final groups = groupByMonth(list);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          if (c.angsuranError.value != null)
            _AngsuranNotice(
              message: c.angsuranError.value!,
              onRetry: c.retryAngsuran,
            ),
          if (list.isEmpty) const _EmptyState(),
          for (final g in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  AppUtils.formatMonthYear(g.month),
                  style: AppTextStyles.poppinsBodySemiBold.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            for (final item in g.items) ...[
              TransaksiRow(
                item: item,
                onTap: () =>
                    Get.toNamed(AppRoutes.transaksiDetail, arguments: item),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (c.isLoadingMore.value)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
          else if (c.hasMore.value)
            Center(
              child: TextButton(
                onPressed: c.loadMore,
                child: const Text('Muat lebih banyak'),
              ),
            ),
        ]),
      ),
    );
  }
}

class _AngsuranNotice extends StatelessWidget {
  const _AngsuranNotice({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.alertBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Angsuran belum bisa dimuat. $message',
              style: AppTextStyles.poppinsCaption,
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text('Belum ada transaksi', style: AppTextStyles.poppinsBodySemiBold),
          const SizedBox(height: 4),
          Text(
            'Transaksi akan muncul di sini.',
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
