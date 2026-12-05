import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/centered_header.dart';
import '../../../core/components/password_strength_bar.dart';
import '../../../core/components/password_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/new_password_controller.dart';

class NewPasswordView extends GetView<NewPasswordController> {
  const NewPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 68, 20, 24),
          child: Column(
            children: [
              // Judul & subjudul memakai Inter, sesuai desain Figma.
              SizedBox(
                width: double.infinity,
                child: CenteredHeader(
                  title: 'Buat Password Baru',
                  subtitle: 'Buat password yang kuat\nuntuk keamanan akun anda',
                  titleStyle: AppTextStyles.body.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                  subtitleStyle: AppTextStyles.body.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              PasswordTextField(
                label: 'Password Baru',
                hint: 'Masukan password baru',
                controller: controller.passwordController,
                onChanged: controller.onPasswordChanged,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 20),
              PasswordTextField(
                label: 'Konfirmasi Password Baru',
                hint: 'Masukan password baru',
                controller: controller.confirmController,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Obx(
                  () => PasswordStrengthBar(score: controller.strength.value),
                ),
              ),
              const SizedBox(height: 54),
              QuickButton(
                text: 'Simpan Perubahan',
                onPressed: controller.save,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                borderRadius: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
