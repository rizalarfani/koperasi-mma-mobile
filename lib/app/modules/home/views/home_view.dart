import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/maroon_pattern.dart';
import '../../../core/components/network_avatar.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../controllers/home_controller.dart';
import '../models/transaksi_simpanan.dart';
import 'widgets/home_banner_carousel.dart';

const _roseSoft = Color(0xFFFDF2F2);
const _textMuted = Color(0xFFBCBCBC);

TextStyle _poppins(
  double size,
  FontWeight weight, {
  Color color = AppColors.textDark,
  double? height,
  double? letterSpacing,
}) => GoogleFonts.poppins(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
);

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: controller.refreshAll,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              // Header + kartu saldo (kartu menimpa header)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _Header(controller: controller),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 142, 20, 0),
                    child: _BalanceCard(controller: controller),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _QuickMenu(),
                    const SizedBox(height: 20),
                    // Sumber: GET /banners. Disembunyikan bila kosong/gagal.
                    HomeBannerCarousel(controller: controller),
                    const _TransactionHeader(),
                    const SizedBox(height: 12),
                    _TransactionSection(controller: controller),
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

/// Ornamen kecil di sela baris profil dan kartu saldo (kartu menutup 50px
/// terbawah header).
const _headerPattern = MaroonPatternPainter(
  plane: Offset(-100, -86),
  triangle: Offset(-150, -60),
  dashes: Offset(-62, -62),
  dot: Offset(10, -74),
);

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final topPad = top > 0 ? top : 24.0;
    return SizedBox(
      height: 192,
      width: double.infinity,
      child: Stack(
        children: [
          // Latar marun tanpa lengkung di bawah, dengan ornamen ringan.
          const Positioned.fill(child: MaroonPattern(painter: _headerPattern)),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topPad + 8, 20, 0),
            child: _content(),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return Row(
      children: [
        Obx(
          () => NetworkAvatar(
            path: controller.profile.value?.photo,
            size: 60,
            onLoadError: controller.session.refreshExpiredPhoto,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Obx(() {
            if (!controller.hasHeaderData) return const _HeaderSkeleton();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppUtils.orDash(controller.userName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(
                    18,
                    FontWeight.w600,
                    color: Colors.white,
                    height: 26 / 18,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      AppUtils.orDash(controller.memberRole),
                      style: _poppins(
                        14,
                        FontWeight.w400,
                        color: Colors.white,
                        height: 20 / 14,
                      ),
                    ),
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        AppUtils.orDash(controller.memberNumber),
                        overflow: TextOverflow.ellipsis,
                        style: _poppins(
                          14,
                          FontWeight.w400,
                          color: Colors.white,
                          height: 20 / 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
        const SizedBox(width: 8),
        // Tidak ada API notifikasi, jadi tanpa badge jumlah.
        InkWell(
          onTap: () => Get.toNamed(AppRoutes.notification),
          child: SizedBox(
            width: 37,
            height: 37,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/home_bell.svg',
                width: 22,
                height: 27,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Placeholder nama/role di header (latar marun → shimmer putih transparan).
class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppShimmer(
      baseColor: Color(0x33FFFFFF),
      highlightColor: Color(0x66FFFFFF),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: 170, height: 16),
          SizedBox(height: 10),
          ShimmerBox(width: 120, height: 12),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.controller});
  final HomeController controller;

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    return Container(
      // Tinggi minimum: bertambah bila ukuran teks sistem diperbesar.
      constraints: const BoxConstraints(minHeight: 100),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F681727), // bayangan bernuansa marun
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            // Ketuk → rincian per jenis simpanan (atau muat ulang bila gagal).
            onTap: controller.openSaldoDetail,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _roseSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      'assets/icons/home_wallet.svg',
                      width: 32,
                      height: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total saldo simpanan',
                          style: _poppins(
                            12,
                            FontWeight.w400,
                            color: AppColors.textSecondary,
                            height: 16 / 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Obx(() => _balanceAmount()),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  SvgPicture.asset(
                    'assets/icons/home_arrow_right.svg',
                    width: 20,
                    height: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _balanceAmount() {
    final saldo = controller.saldo.value;
    if (saldo == null) {
      if (controller.isLoadingSaldo.value) {
        return const AppShimmer(child: ShimmerBox(width: 150, height: 26));
      }
      return Text(
        'Gagal memuat saldo · ketuk untuk coba lagi',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _poppins(
          12,
          FontWeight.w500,
          color: AppColors.error,
          height: 16 / 12,
        ),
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
              style: _poppins(24, FontWeight.w600, height: 32 / 24),
            ),
          ),
        ),
        const SizedBox(width: 2),
        // Ikon mengikuti kolom password: mata = ketuk untuk menampilkan.
        IconButton(
          onPressed: controller.toggleSaldoVisibility,
          tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          iconSize: 20,
          color: AppColors.textSecondary,
          icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ],
    );
  }
}

class _QuickMenu extends StatelessWidget {
  const _QuickMenu();

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Simpan', 'assets/icons/home_menu_simpan.svg', AppRoutes.simpanan),
      ('Pinjam', 'assets/icons/home_menu_pinjam.svg', AppRoutes.loanSimulation),
      ('Tarik Dana', 'assets/icons/home_menu_tarik.svg', AppRoutes.tarikDana),
      (
        'Kredit Barang',
        'assets/icons/home_menu_kredit.svg',
        AppRoutes.pembiayaanSimulasi,
      ),
    ];
    // Tinggi mengikuti label terpanjang agar keempat kotak sejajar.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (label, icon, route)) in items.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Material(
                color: _roseSoft,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Get.toNamed(route),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                    child: Column(
                      children: [
                        ExcludeSemantics(
                          child: SvgPicture.asset(icon, width: 36, height: 36),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _poppins(12, FontWeight.w500, height: 1.25),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TransactionHeader extends StatelessWidget {
  const _TransactionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Transaksi Terakhir',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _poppins(12, FontWeight.w700),
          ),
        ),
        InkWell(
          onTap: () => Get.offAllNamed(AppRoutes.transaksi),
          child: Row(
            children: [
              Text(
                'Lihat Semua',
                style: _poppins(12, FontWeight.w400, color: AppColors.primary),
              ),
              const SizedBox(width: 4),
              SvgPicture.asset(
                'assets/icons/home_arrow_right_sm.svg',
                width: 12,
                height: 12,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Daftar "Transaksi Terakhir": shimmer saat memuat, kosong, gagal, atau data.
class _TransactionSection extends StatelessWidget {
  const _TransactionSection({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.transaksi.toList();
      if (items.isEmpty) {
        if (controller.isLoadingTransaksi.value) {
          return const ShimmerList(itemCount: 4, spacing: 6);
        }
        final error = controller.transaksiError.value;
        if (error != null) {
          return ErrorRetryView(
            compact: true,
            message: error,
            onRetry: controller.loadTransaksi,
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text(
              'Belum ada transaksi',
              style: _poppins(
                12,
                FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        );
      }
      return Column(
        children: [
          for (final t in items) ...[
            _TransactionCard(item: t),
            const SizedBox(height: 6),
          ],
        ],
      );
    });
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.item});
  final TransaksiSimpanan item;

  @override
  Widget build(BuildContext context) {
    final income = item.isSetor;
    final amountColor = income ? AppColors.success : AppColors.error;
    final sign = income ? '+' : '-';
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A1A1014),
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: income ? const Color(0xFFB7E2B9) : const Color(0xFFFDD1D9),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              income
                  ? 'assets/icons/home_arrow_up.svg'
                  : 'assets/icons/home_arrow_down.svg',
              width: 16,
              height: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(12, FontWeight.w600),
                ),
                Text(
                  AppUtils.formatDate(item.createdAt),
                  style: _poppins(12, FontWeight.w600, color: _textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$sign ${AppUtils.formatRupiah(item.nominal)}',
            style: _poppins(12, FontWeight.w600, color: amountColor),
          ),
        ],
      ),
    );
  }
}
