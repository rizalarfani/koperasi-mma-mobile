import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/action_card.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/filter_chip_bar.dart';
import '../../../core/components/maroon_tab_header.dart';
import '../../../core/components/segmented_switch.dart';
import '../../../core/components/status_badge.dart';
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

/// Tab Pinjam: header marun berornamen, kartu aksi simulasi (Dana Tunai dan
/// Kredit Barang) yang menjorok dari header, segmen, filter status, lalu
/// riwayat pengajuan.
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

  /// Lebih rendah dari header Simpan (192): hanya judul dan satu baris.
  static const _headerHeight = 150.0;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface, // putih, sama dengan Home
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
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                MaroonTabHeader(
                  title: 'Pinjaman',
                  minHeight: _headerHeight,
                  child: Text(
                    'Simulasikan, ajukan, dan pantau pinjaman',
                    style: AppTextStyles.poppinsBody.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ),
                // Kartu aksi berada di kotak layoutnya sendiri; latar header yang
                // menjulur ke belakangnya (lihat [MaroonTabHeader]).
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ActionCard(
                        items: [
                          ActionCardItem(
                            label: 'Simulasi Dana Tunai',
                            icon: const Icon(
                              Icons.payments_outlined,
                              size: 28,
                              color: AppColors.primary,
                            ),
                            onTap: () => Get.toNamed(AppRoutes.loanSimulation),
                          ),
                          ActionCardItem(
                            label: 'Simulasi Kredit Barang',
                            icon: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 28,
                              color: AppColors.primary,
                            ),
                            onTap: () =>
                                Get.toNamed(AppRoutes.pembiayaanSimulasi),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: SegmentedSwitch<bool>(
                        options: const [
                          (false, 'Dana Tunai'),
                          (true, 'Kredit Barang'),
                        ],
                        selected: goods,
                        onChanged: (v) => c.showPembiayaan.value = v,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Obx(
                        () => FilterChipBar(
                          labels: [
                            for (final f in _filters) f?.label ?? 'Semua',
                          ],
                          selectedIndex: _filters.indexOf(
                            p == null ? c.status.value : p.status.value,
                          ),
                          onSelected: (i) =>
                              (p?.setStatus ?? c.setStatus)(_filters[i]),
                        ),
                      ),
                    ),
                    Obx(
                      () => p == null
                          ? _body<LoanRecord>(
                              c,
                              filtered: c.status.value != null,
                              emptyTitle: 'Belum ada pengajuan pinjaman',
                              filteredTitle:
                                  'Tidak ada pinjaman dengan status ini',
                              card: (r) => _LoanCard(
                                record: r,
                                onTap: () => Get.toNamed(
                                  AppRoutes.loanDetail,
                                  arguments: r,
                                ),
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
                    const SizedBox(height: 24),
                  ],
                ),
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
        return const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: AppShimmer(child: ShimmerList(itemCount: 3)),
        );
      }
      final error = c.error.value;
      if (error != null) {
        return ErrorRetryView(message: error, onRetry: c.load);
      }
      return _Empty(
        filtered: filtered,
        title: filtered ? filteredTitle : emptyTitle,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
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
        ],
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
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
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
                    child: _StatusChip(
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

/// Status berupa chip berlatar warna, cukup teks (tanpa titik penanda).
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.tone});
  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.poppinsCaption.copyWith(
          color: tone.foreground,
          fontWeight: FontWeight.w600,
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
