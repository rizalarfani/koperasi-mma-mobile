import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/components/app_bottom_nav.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/network_avatar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/profile_controller.dart';

TextStyle _poppins(
  double size,
  FontWeight weight, {
  Color color = AppColors.textDark,
  double? height,
}) => GoogleFonts.poppins(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _Header(controller: controller),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 27, 20, 24),
              child: _SettingsCard(controller: controller),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 260,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Stack(
        children: [
          // Judul + tombol kembali
          Positioned(
            left: 20,
            right: 20,
            top: 44,
            child: SizedBox(
              height: 24,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    'Profil Saya',
                    style: _poppins(
                      16,
                      FontWeight.w500,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: controller.goBack,
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: SvgPicture.asset(
                          'assets/icons/profile_back.svg',
                          width: 24,
                          height: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Avatar + tombol kamera
          Positioned(
            top: 98,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 90,
                height: 90,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Obx(
                      () => NetworkAvatar(
                        path: controller.profile.value?.photo,
                        size: 90,
                        onLoadError: controller.session.refreshExpiredPhoto,
                      ),
                    ),
                    Positioned(
                      right: -8,
                      bottom: -8,
                      child: InkWell(
                        onTap: controller.changePhoto,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: SvgPicture.asset(
                            'assets/icons/profile_camera.svg',
                            width: 15,
                            height: 14,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Nama + email
          Positioned(
            left: 0,
            right: 0,
            top: 198,
            child: Obx(() {
              final p = controller.profile.value;
              if (p == null && controller.isLoading.value) {
                return const _HeaderSkeleton();
              }
              if (p == null) {
                return _HeaderError(
                  message: controller.error.value,
                  onRetry: controller.reload,
                );
              }
              return Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          AppUtils.orDash(p.namaLengkap),
                          overflow: TextOverflow.ellipsis,
                          style: _poppins(
                            14,
                            FontWeight.w600,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                      ),
                      if (p.isVerified) ...[
                        const SizedBox(width: 2),
                        SvgPicture.asset(
                          'assets/icons/profile_verify.svg',
                          width: 20,
                          height: 20,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    AppUtils.orDash(p.email),
                    style: _poppins(
                      12,
                      FontWeight.w400,
                      color: AppColors.outlineForm,
                      height: 1,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Placeholder nama + email di header (latar maroon → shimmer putih transparan).
class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppShimmer(
      baseColor: Color(0x33FFFFFF),
      highlightColor: Color(0x66FFFFFF),
      child: Column(
        children: [
          ShimmerBox(width: 140, height: 14),
          SizedBox(height: 9),
          ShimmerBox(width: 180, height: 12),
        ],
      ),
    );
  }
}

class _HeaderError extends StatelessWidget {
  const _HeaderError({required this.message, required this.onRetry});
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onRetry,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        child: Column(
          children: [
            Text(
              message ?? 'Gagal memuat profil',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _poppins(
                12,
                FontWeight.w400,
                color: AppColors.outlineForm,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ketuk untuk coba lagi',
              style: _poppins(
                12,
                FontWeight.w600,
                color: Colors.white,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.controller});
  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineForm, width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengaturan Akun',
            style: _poppins(16, FontWeight.w600, height: 24 / 16),
          ),
          const SizedBox(height: 22),
          _MenuItem(
            icon: 'assets/icons/profile_user.svg',
            label: 'Detail Data Diri',
            onTap: controller.openPersonalData,
          ),
          const _Divider(indent: 52),
          _MenuItem(
            icon: 'assets/icons/profile_card.svg',
            label: 'Kartu Anggota',
            onTap: controller.openMemberCard,
          ),
          const _Divider(indent: 52),
          _MenuItem(
            icon: 'assets/icons/profile_shield.svg',
            label: 'Keamanan',
            onTap: controller.openSecurity,
          ),
          const SizedBox(height: 12),
          const _Divider(),
          const SizedBox(height: 14),
          _MenuItem(
            icon: 'assets/icons/profile_logout.svg',
            label: 'Keluar',
            danger: true,
            onTap: controller.logout,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({this.indent = 0});
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Opacity(
        opacity: 0.65,
        child: Container(height: 0.6, color: AppColors.outlineForm),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final base = danger ? AppColors.error : AppColors.primary;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: base.withValues(alpha: danger ? 0.07 : 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(icon, width: 24, height: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: _poppins(
                  14,
                  FontWeight.w500,
                  color: danger ? AppColors.error : AppColors.textDark,
                  height: 20 / 14,
                ),
              ),
            ),
            if (!danger)
              SvgPicture.asset(
                'assets/icons/profile_chevron.svg',
                width: 16,
                height: 16,
              ),
          ],
        ),
      ),
    );
  }
}
