import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 48),
            const _Header(),
            const SizedBox(height: 25),
            Expanded(
              child: Stack(
                children: [
                  // Ilustrasi (tertutup sebagian oleh card form)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Image.asset(
                      'assets/images/login_illustration.png',
                      height: 262,
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Card form
                  Positioned(
                    top: 219,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _FormCard(controller: controller),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Selamat Datang',
          style: AppTextStyles.poppinsHeading.copyWith(
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'masuk untuk melanjutkan\nakun anda',
          textAlign: TextAlign.center,
          style: AppTextStyles.poppinsBodyLarge,
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final LoginController controller;

  const _FormCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.outlineForm)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomTextField(
              label: 'NIPY / Email',
              hint: 'Masukan NIPY / Email',
              controller: controller.identifierController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 20),
            Obx(
              () => CustomTextField(
                label: 'Password',
                hint: 'Masukan password',
                controller: controller.passwordController,
                obscureText: controller.isPasswordHidden.value,
                textInputAction: TextInputAction.done,
                suffixIcon: IconButton(
                  onPressed: controller.togglePasswordVisibility,
                  icon: Icon(
                    controller.isPasswordHidden.value
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textPlaceholder,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Obx(
                  () => SizedBox(
                    width: 18,
                    height: 18,
                    child: Checkbox(
                      value: controller.rememberMe.value,
                      onChanged: controller.toggleRememberMe,
                      activeColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('Ingat saya', style: AppTextStyles.label),
                const Spacer(),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: controller.forgotPassword,
                    child: Text(
                      'Lupa password?',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 56),
            QuickButton(
              text: 'Masuk',
              onPressed: controller.login,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.surface,
              borderRadius: 10,
            ),
            const SizedBox(height: 38),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Belum menjadi anggota? ',
                  style: AppTextStyles.poppinsBody,
                ),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: controller.goToRegister,
                    child: Text(
                      'Daftar sekarang',
                      style: AppTextStyles.poppinsBody.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
