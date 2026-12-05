import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/filter_chip_bar.dart';
import '../../../core/components/segmented_switch.dart';
import '../../../core/components/status_badge.dart';
import '../../../core/components/tab_page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/paged_list_controller.dart';
import '../../../routes/app_pages.dart';
import '../controllers/loan_list_controller.dart';
import '../controllers/pembiayaan_list_controller.dart';
import '../models/loan_record.dart';
import '../models/pembiayaan_record.dart';

/// Warna lencana untuk status pinjaman.
BadgeTone loanTone(LoanStatus s) => switch (s) {
  LoanStatus.menunggu => BadgeTone.warning,
  LoanStatus.diproses => BadgeTone.info,
  LoanStatus.disetujui => BadgeTone.success,
  LoanStatus.lunas => BadgeTone.success,
  LoanStatus.ditolak => BadgeTone.error,
  LoanStatus.lainnya => BadgeTone.neutral,
};

/// Tab Pinjam: ajakan simulasi + riwayat pengajuan pinjaman.
class LoanListView extends GetView<LoanListController> {
  const LoanListView({super.key});

  /// Pilihan filter: semua + tiap status yang dikenal.
  static final _filters = <LoanStatus?>[
    null,
    LoanStatus.menunggu,
    LoanStatus.diproses,
    LoanStatus.disetujui,
    LoanStatus.ditolak,
    LoanStatus.lunas,
  ];

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.pageTint,
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      body: Obx(() {
        final goods = c.showPembiayaan.value;
        // Controller kredit barang baru dibuat saat segmennya dibuka.
        final p = goods ? Get.find<PembiayaanListController>() : null;
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: p?.load ?? c.load,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 240) (p?.loadMore ?? c.loadMore)();
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: TabPageHeader(
                    title: 'Pinjaman',
                    child: goods
                        ? _SimulationCta(
                            title: 'Butuh barang?',
                            subtitle:
                                'Simulasikan kredit barang dan lihat angsurannya',
                            onTap: () =>
                                Get.toNamed(AppRoutes.pembiayaanSimulasi),
                          )
                        : _SimulationCta(
                            title: 'Butuh dana?',
                            subtitle:
                                'Simulasikan pinjaman dan lihat angsurannya',
                            onTap: () => Get.toNamed(AppRoutes.loanSimulation),
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: SegmentedSwitch<bool>(
                      options: const [
                        (false, 'Dana Tunai'),
                        (true, 'Kredit Barang'),
                      ],
                      selected: goods,
                      onChanged: (v) => c.showPembiayaan.value = v,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Obx(
                      () => FilterChipBar(
                        labels: [for (final f in _filters) f?.label ?? 'Semua'],
                        selectedIndex: _filters.indexOf(
                          p == null ? c.status.value : p.status.value,
                        ),
                        onSelected: (i) =>
                            (p?.setStatus ?? c.setStatus)(_filters[i]),
                      ),
                    ),
                  ),
                ),
                Obx(
                  () => p == null
                      ? _body<LoanRecord>(
                          c,
                          filtered: c.status.value != null,
                          emptyTitle: 'Belum ada pengajuan pinjaman',
                          filteredTitle: 'Tidak ada pinjaman dengan status ini',
                          card: (r) => _LoanCard(
                            record: r,
                            onTap: () =>
                                Get.toNamed(AppRoutes.loanDetail, arguments: r),
                          ),
                        )
                      : _body<PembiayaanRecord>(
                          p,
                          filtered: p.status.value != null,
                          emptyTitle: 'Belum ada pengajuan kredit barang',
                          filteredTitle:
                              'Tidak ada kredit barang dengan status ini',
                          card: (r) => _LoanCard(
                            record: r.loan,
                            title: r.title,
                            onTap: () => Get.toNamed(
                              AppRoutes.pembiayaanDetail,
                              arguments: r,
                            ),
                          ),
                        ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _body<T>(
    PagedListController<T> c, {
    required bool filtered,
    required String emptyTitle,
    required String filteredTitle,
    required Widget Function(T item) card,
  }) {
    final list = c.items.toList();
    if (list.isEmpty) {
      if (c.isLoading.value) {
        return const SliverPadding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverToBoxAdapter(
            child: AppShimmer(child: ShimmerList(itemCount: 3)),
          ),
        );
      }
      final error = c.error.value;
      if (error != null) {
        return SliverToBoxAdapter(
          child: ErrorRetryView(message: error, onRetry: c.load),
        );
      }
      return SliverToBoxAdapter(
        child: _Empty(
          filtered: filtered,
          title: filtered ? filteredTitle : emptyTitle,
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          for (final item in list) ...[card(item), const SizedBox(height: 12)],
          if (c.isLoadingMore.value)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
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

class _SimulationCta extends StatelessWidget {
  const _SimulationCta({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.alertBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calculate_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.poppinsBodySemiBold),
                    Text(
                      subtitle,
                      style: AppTextStyles.poppinsCaption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({required this.record, required this.onTap, this.title});
  final LoanRecord record;

  /// Pengganti nama produk (mis. nama barang pada kredit barang).
  final String? title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = record.status;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.listDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title ?? record.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.poppinsBodySemiBold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: StatusBadge(
                      label: status == LoanStatus.lainnya
                          ? (record.statusPengajuan ?? status.label)
                          : status.badgeLabel,
                      tone: loanTone(status),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppUtils.formatRupiah(record.nominalPinjaman),
                  style: AppTextStyles.poppinsHeading3,
                ),
              ),
              Text(
                'Diajukan ${AppUtils.formatDate(record.submittedAt)}',
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.listDivider),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Tenor',
                      value: record.tenorBulan == null
                          ? '-'
                          : '${record.tenorBulan} bulan',
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      label: 'Angsuran/bulan',
                      value: AppUtils.formatRupiah(record.angsuranPerBulan),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppTextStyles.poppinsBodySemiBold),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filtered, required this.title});
  final bool filtered;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
      child: Column(
        children: [
          const Icon(
            Icons.request_quote_outlined,
            size: 48,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.poppinsBodySemiBold,
          ),
          const SizedBox(height: 4),
          Text(
            filtered
                ? 'Coba pilih status lain.'
                : 'Mulai dengan simulasi untuk melihat perkiraan angsuran.',
            textAlign: TextAlign.center,
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
