import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../data/network/api_constants.dart';
import '../../../../core/components/app_shimmer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../controllers/home_controller.dart';
import '../../models/home_banner.dart';

/// Banner promosi di Home: carousel gambar dari `GET /banners` + indikator.
///
/// - Memuat → shimmer.
/// - Gagal atau tidak ada banner → bagian ini disembunyikan seluruhnya
///   (banner hanya pelengkap; tidak boleh mengotori Home dengan pesan error).
class HomeBannerCarousel extends StatelessWidget {
  const HomeBannerCarousel({super.key, required this.controller});

  final HomeController controller;

  static const double height = 130;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingBanners.value && controller.banners.isEmpty) {
        return const AppShimmer(
          child: ShimmerBox(width: double.infinity, height: height, radius: 8),
        );
      }
      final banners = controller.banners.toList();
      if (banners.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: PageView.builder(
                controller: controller.pageController,
                itemCount: banners.length,
                onPageChanged: controller.onBannerChanged,
                itemBuilder: (_, i) => _BannerSlide(banner: banners[i]),
              ),
            ),
          ),
          if (banners.length > 1) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: _Dots(controller: controller, count: banners.length),
            ),
          ],
          const SizedBox(height: 12),
        ],
      );
    });
  }
}

class _BannerSlide extends StatelessWidget {
  const _BannerSlide({required this.banner});
  final HomeBanner banner;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          ApiConstants.assetUrl(banner.imageUrl!),
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : const AppShimmer(
                  child: ShimmerBox(
                    width: double.infinity,
                    height: HomeBannerCarousel.height,
                    radius: 0,
                  ),
                ),
          errorBuilder: (_, _, _) => const _BrokenImage(),
        ),
        if (banner.title != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 22, 14, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xB3000000)],
                ),
              ),
              child: Text(
                banner.title!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Gambar gagal dimuat: latar marun dengan ikon (tetap serasi dengan tema).
class _BrokenImage extends StatelessWidget {
  const _BrokenImage();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Colors.white54,
        size: 32,
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.controller, required this.count});
  final HomeController controller;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 10,
              height: 10,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == controller.bannerIndex.value
                    ? AppColors.primary
                    : AppColors.neutralGrey,
              ),
            ),
        ],
      ),
    );
  }
}
