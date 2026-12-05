import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/centered_header.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/forgot_password_controller.dart';

class ForgotPasswordView extends GetView<ForgotPasswordController> {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 68, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                width: double.infinity,
                child: CenteredHeader(
                  title: 'Reset Password',
                  subtitle: 'Masukan alamat email anda\nyang sudah terdaftar',
                ),
              ),
              const SizedBox(height: 28),
              CustomTextField(
                label: 'Email',
                hint: 'Masukan email aktif',
                controller: controller.emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 56),
              QuickButton(
                text: 'Verifikasi Email',
                onPressed: controller.verifyEmail,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                borderRadius: 10,
              ),
              const SizedBox(height: 120),
              Center(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: controller.backToLogin,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          controller.openedFromSecurity
                              ? 'Kembali'
                              : 'Kembali ke halaman login',
                          style: AppTextStyles.body.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
