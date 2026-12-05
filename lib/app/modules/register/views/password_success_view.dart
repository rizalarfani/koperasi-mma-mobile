import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/password_success_controller.dart';

class PasswordSuccessView extends GetView<PasswordSuccessController> {
  const PasswordSuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ilustrasi, menempel di atas kartu putih bawah.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 125,
            child: _Illustration(),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 68, 20, 0),
              child: Column(
                children: [
                  SvgPicture.asset(
                    'assets/icons/check_notify.svg',
                    width: 100,
                    height: 100,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Password Berhasil Diubah',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.poppinsHeading.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Silahkan login kembali\ndengan password baru Anda',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.poppinsBodyLarge.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 46, 20, 46),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(
                  top: BorderSide(color: AppColors.outlineForm),
                  left: BorderSide(color: AppColors.outlineForm),
                  right: BorderSide(color: AppColors.outlineForm),
                ),
              ),
              child: QuickButton(
                text: 'Kembali ke Login',
                onPressed: controller.backToLogin,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                borderRadius: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gambar 1536x1024 dipotong seperti di Figma (lebar 123,2%, geser -14,42%).
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return ClipRect(
          child: SizedBox(
            height: 323 * w / 393,
            width: w,
            child: Stack(
              children: [
                Positioned(
                  left: -0.1442 * w,
                  width: 1.232 * w,
                  top: 0,
                  bottom: 0,
                  child: Image.asset(
                    'assets/images/success_illustration.png',
                    fit: BoxFit.fill,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
