import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/app_shimmer.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/filter_chip_bar.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/segmented_switch.dart';
import '../../../core/components/status_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/pengajuan_saya_controller.dart';
import '../models/pengajuan.dart';
import '../utils/pengajuan_display.dart';

/// Daftar pengajuan penarikan dan setoran milik anggota.
class PengajuanSayaView extends GetView<PengajuanSayaController> {
  const PengajuanSayaView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Pengajuan Saya'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Obx(
              () => SegmentedSwitch<JenisPengajuan>(
                options: [for (final k in JenisPengajuan.values) (k, k.label)],
                selected: c.kind.value,
                onChanged: c.setKind,
              ),
            ),
          ),
          Obx(() {
            final statuses = c.kind.value.statuses;
            final selected = c.status.value;
            return FilterChipBar(
              labels: ['Semua', ...statuses],
              selectedIndex: selected == null
                  ? 0
                  : statuses.indexOf(selected) + 1,
              onSelected: (i) => c.setStatus(i == 0 ? null : statuses[i - 1]),
            );
          }),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: c.load,
              child: Obx(() => _body(c)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(PengajuanSayaController c) {
    if (c.isLoading.value) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const [AppShimmer(child: ShimmerList(itemCount: 4))],
      );
    }
    final error = c.error.value;
    if (error != null) {
      return ListView(
        children: [ErrorRetryView(message: error, onRetry: c.load)],
      );
    }
    if (c.items.isEmpty) {
      final status = c.status.value;
      final kind = c.kind.value.label.toLowerCase();
      // ListView agar tetap bisa ditarik untuk memuat ulang.
      return ListView(
        children: [
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: status == null
                ? 'Belum ada pengajuan $kind'
                : 'Tidak ada $kind berstatus $status',
            message: status == null
                ? 'Pengajuan yang Anda kirim akan tampil di sini beserta '
                      'prosesnya.'
                : 'Pilih "Semua" untuk melihat pengajuan lainnya.',
            actionLabel: status == null
                ? (c.kind.value == JenisPengajuan.tarik
                      ? 'Tarik dana'
                      : 'Ajukan setoran')
                : null,
            onAction: status == null ? c.create : null,
          ),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        for (final (month, items) in groupByMonth(c.items.toList())) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Semantics(
              header: true,
              child: Text(
                month,
                style: AppTextStyles.poppinsBodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          for (final item in items) ...[
            _Card(item: item, onTap: () => c.open(item)),
            const SizedBox(height: 8),
          ],
        ],
        if (c.hasMore.value)
          Center(
            child: c.isLoadingMore.value
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : TextButton(
                    onPressed: c.loadMore,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text('Muat lebih banyak'),
                  ),
          ),
      ],
    );
  }
}

/// Status tampil sebuah pengajuan.
String? statusOf(Pengajuan item) => switch (item) {
  PengajuanSetoran() => item.statusLabel,
  PengajuanTarik() => item.status,
};

/// Satu pengajuan: ikon jenis, nama simpanan, rekening/kategori, status
/// beserta tanggal terakhir diperbarui, dan nominal di kanan.
class _Card extends StatelessWidget {
  const _Card({required this.item, required this.onTap});

  final Pengajuan item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyles.poppinsCaption.copyWith(
      color: AppColors.textSecondary,
    );
    final item = this.item;
    final isSetoran = item is PengajuanSetoran;
    final subtitle = switch (item) {
      PengajuanTarik() =>
        rekeningLabel(item.namaBank, item.noRekening) ?? item.jenis?.kategori,
      PengajuanSetoran() => item.jenis?.kategori,
    };
    final date = item.updatedAt ?? item.createdAt;
    final radius = BorderRadius.circular(10);

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.listDivider),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.alertBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isSetoran
                      ? Icons.autorenew_rounded
                      : Icons.north_east_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.jenis?.nama ?? item.jenisLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.poppinsBodySemiBold,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: muted,
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        // Status cukup teks berwarna (tanpa titik penanda).
                        Text(
                          statusOf(item) ?? 'Tidak diketahui',
                          style: AppTextStyles.poppinsCaption.copyWith(
                            color: BadgeTone.fromStatus(
                              statusOf(item),
                            ).foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (date != null)
                          Text('· ${AppUtils.formatDate(date)}', style: muted),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppUtils.formatRupiah(item.nominal),
                        style: AppTextStyles.poppinsBodySemiBold.copyWith(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (isSetoran) Text('/ bulan', style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
