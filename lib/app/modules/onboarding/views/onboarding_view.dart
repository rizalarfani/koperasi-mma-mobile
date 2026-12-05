import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/quick_button.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      // Isi memenuhi layar; baru bisa digulir bila teks dan tombol tidak
      // muat (mis. huruf perangkat diperbesar di layar pendek).
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Logo & Text
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Text(
                              'H',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Koperasi Maju Bersama',
                                style: AppTextStyles.h4.copyWith(
                                  color: AppColors.surface,
                                ),
                              ),
                              Text(
                                'Universitas Harkat Negeri',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.border,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Ilustrasi mengisi sisa ruang: tinggi maksimal 300, dan
                    // mengecil di layar pendek agar teks dan tombol tetap muat.
                    // Stack + Positioned membuatnya tidak ikut dihitung sebagai
                    // tinggi isi, jadi ia mengecil lebih dulu sebelum ada scroll.
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/icons/onboarding.svg',
                                height: 300,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Text Content
                    Text(
                      'Kelola Masa Depan\nBersama Koperasi',
                      style: AppTextStyles.h1.copyWith(
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Simpan, Pinjam dan Tumbuh Bersama',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.border,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // CTA Button
                    Obx(
                      () => controller.isChecking.value
                          // Cek sesi tersimpan: hindari tombol "Masuk" berkedip.
                          ? const AppShimmer(
                              baseColor: Color(0x33FFFFFF),
                              highlightColor: Color(0x66FFFFFF),
                              child: ShimmerBox(
                                width: double.infinity,
                                height: 52,
                                radius: 12,
                              ),
                            )
                          : QuickButton(
                              text: 'Masuk',
                              onPressed: () => controller.goToLogin(),
                            ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
