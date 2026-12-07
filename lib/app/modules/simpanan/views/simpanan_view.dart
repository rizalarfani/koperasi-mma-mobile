import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../core/components/action_card.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/maroon_tab_header.dart';
import '../../../core/constants/app_constants.dart';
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
  'khusus' => Icons.workspace_premium_outlined,
  _ => Icons.account_balance_wallet_outlined,
};

/// Tab Simpan: header marun berisi total saldo, kartu aksi yang menjorok
/// dari header, lalu kartu per jenis simpanan.
class SimpananView extends GetView<SimpananController> {
  const SimpananView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface, // putih, sama dengan Home
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            MaroonTabHeader(
              title: 'Simpanan',
              child: _TotalSaldo(controller: c),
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
                        label: 'Setor Rutin',
                        icon: SvgPicture.asset(
                          'assets/icons/home_menu_simpan.svg',
                          width: 30,
                          height: 30,
                        ),
                        onTap: () => Get.toNamed(AppRoutes.setoranRutin),
                      ),
                      ActionCardItem(
                        label: 'Tarik Dana',
                        icon: SvgPicture.asset(
                          'assets/icons/home_menu_tarik.svg',
                          width: 30,
                          height: 30,
                        ),
                        onTap: () => Get.toNamed(AppRoutes.tarikDana),
                      ),
                      ActionCardItem(
                        label: 'Pengajuan saya',
                        icon: const Icon(
                          Icons.assignment,
                          size: 28,
                          color: AppColors.primary,
                        ),
                        onTap: () => Get.toNamed(AppRoutes.pengajuanSaya),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: Obx(() => _body(c)),
                ),
              ],
            ),
          ],
        ),
      ),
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
    final hidden = c.hideSaldo.value;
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
            hidden: hidden,
            onTap: () => Get.toNamed(
              AppRoutes.simpananDetail,
              arguments: {'row': row, 'share': c.share(row)},
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// "Total saldo simpanan" dan nominalnya (dengan tombol mata) di header.
class _TotalSaldo extends StatelessWidget {
  const _TotalSaldo({required this.controller});
  final SimpananController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total saldo simpanan',
          style: AppTextStyles.poppinsBody.copyWith(color: Colors.white70),
        ),
        Obx(_total),
      ],
    );
  }

  Widget _total() {
    final saldo = controller.saldo.value;
    if (saldo == null) {
      if (controller.isLoading.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: AppShimmer(
            baseColor: Color(0x33FFFFFF),
            highlightColor: Color(0x66FFFFFF),
            child: ShimmerBox(width: 200, height: 28),
          ),
        );
      }
      // Pesan lengkap dan tombol coba lagi ada di bawah.
      return Text(
        'Gagal dimuat',
        style: AppTextStyles.poppinsBodySemiBold.copyWith(color: Colors.white),
      );
    }
    final hidden = controller.hideSaldo.value;
    return Row(
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hidden
                  ? AppConstants.maskedSaldo
                  : AppUtils.formatRupiah(saldo.total),
              style: AppTextStyles.poppinsHeading.copyWith(
                color: Colors.white,
                fontSize: 28,
                height: 36 / 28,
              ),
            ),
          ),
        ),
        const SizedBox(width: 2),
        // Ikon mengikuti Home: mata = ketuk untuk menampilkan.
        IconButton(
          onPressed: controller.toggleSaldoVisibility,
          tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          iconSize: 20,
          color: Colors.white70,
          icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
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
    required this.hidden,
    required this.onTap,
  });

  final SaldoRow row;
  final double share;

  /// Nominal disamarkan (tombol mata di header).
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).round();
    final amount = hidden
        ? AppConstants.maskedSaldo
        : AppUtils.formatRupiah(row.saldo);
    return Semantics(
      button: true,
      label: hidden
          ? 'Simpanan ${row.kategori}, saldo disembunyikan, $percent persen dari total'
          : 'Simpanan ${row.kategori}, $amount, $percent persen dari total',
      // Isi disembunyikan dari pembaca layar, jadi aksi ketuk InkWell ikut
      // hilang: pasang di sini.
      onTap: onTap,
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
                  child: Text(amount, style: AppTextStyles.poppinsHeading3),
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
