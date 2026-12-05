import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/tab_page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../home/models/saldo_simpanan.dart';
import '../controllers/simpanan_controller.dart';

/// Keterangan singkat per jenis simpanan.
String kategoriDescription(String kategori) => switch (kategori.toLowerCase()) {
  'pokok' => 'Setoran awal sebagai anggota',
  'wajib' => 'Iuran rutin bulanan',
  'sukarela' => 'Setoran fleksibel kapan saja',
  _ => 'Simpanan koperasi',
};

IconData kategoriIcon(String kategori) => switch (kategori.toLowerCase()) {
  'pokok' => Icons.verified_user_outlined,
  'wajib' => Icons.event_repeat_outlined,
  'sukarela' => Icons.savings_outlined,
  _ => Icons.account_balance_wallet_outlined,
};

/// Tab Simpan: total saldo dan kartu per jenis simpanan.
class SimpananView extends GetView<SimpananController> {
  const SimpananView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.pageTint,
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            Obx(() => TabPageHeader(title: 'Simpanan', child: _hero(c))),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _PengajuanActions(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Obx(() => _body(c)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(SimpananController c) {
    final saldo = c.saldo.value;
    if (saldo == null) {
      return c.isLoading.value
          ? const AppShimmer(
              baseColor: Color(0x33FFFFFF),
              highlightColor: Color(0x66FFFFFF),
              child: ShimmerBox(width: 200, height: 36),
            )
          : const SizedBox.shrink();
    }
    final updated = saldo.lastUpdated;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total saldo simpanan',
          style: AppTextStyles.poppinsBody.copyWith(color: Colors.white70),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppUtils.formatRupiah(saldo.total),
            style: AppTextStyles.poppinsHeading.copyWith(
              color: Colors.white,
              fontSize: 32,
              height: 40 / 32,
            ),
          ),
        ),
        if (updated != null) ...[
          const SizedBox(height: 4),
          Text(
            'Diperbarui ${AppUtils.formatDate(updated)}',
            style: AppTextStyles.poppinsCaption.copyWith(color: Colors.white70),
          ),
        ],
      ],
    );
  }

  Widget _body(SimpananController c) {
    final saldo = c.saldo.value;
    if (saldo == null) {
      if (c.isLoading.value) {
        return const AppShimmer(child: ShimmerList(itemCount: 3));
      }
      return ErrorRetryView(
        message: c.error.value ?? 'Gagal memuat saldo.',
        onRetry: c.load,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Rincian per jenis',
            style: AppTextStyles.poppinsBodySemiBold,
          ),
        ),
        const SizedBox(height: 12),
        for (final row in saldo.rows) ...[
          _KategoriCard(
            row: row,
            share: c.share(row),
            onTap: () => Get.toNamed(
              AppRoutes.simpananDetail,
              arguments: {'row': row, 'share': c.share(row)},
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () => Get.offAllNamed(AppRoutes.transaksi),
          icon: const Icon(Icons.receipt_long_outlined, size: 20),
          label: const Text('Lihat semua transaksi'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

/// Aksi pengajuan simpanan. Tidak bergantung pada pemuatan saldo.
class _PengajuanActions extends StatelessWidget {
  const _PengajuanActions();

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Get.toNamed(AppRoutes.setoranRutin),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.primary),
                  shape: shape,
                ),
                child: const Text('Setor Rutin', textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Get.toNamed(AppRoutes.tarikDana),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.surface,
                  shape: shape,
                ),
                child: const Text('Tarik Dana', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Get.toNamed(AppRoutes.pengajuanSaya),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: AppColors.primary,
          ),
          child: const Row(
            children: [
              Icon(Icons.assignment_outlined, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('Pengajuan saya')),
              Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _KategoriCard extends StatelessWidget {
  const _KategoriCard({
    required this.row,
    required this.share,
    required this.onTap,
  });

  final SaldoRow row;
  final double share;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).round();
    return Semantics(
      button: true,
      label:
          'Simpanan ${row.kategori}, ${AppUtils.formatRupiah(row.saldo)}, $percent persen dari total',
      excludeSemantics: true,
      child: Material(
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.alertBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        kategoriIcon(row.kategori),
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Simpanan ${row.kategori}',
                            style: AppTextStyles.poppinsBodySemiBold,
                          ),
                          Text(
                            kategoriDescription(row.kategori),
                            style: AppTextStyles.poppinsCaption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppUtils.formatRupiah(row.saldo),
                    style: AppTextStyles.poppinsHeading3,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: share,
                    minHeight: 6,
                    backgroundColor: AppColors.listDivider,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$percent% dari total saldo',
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
