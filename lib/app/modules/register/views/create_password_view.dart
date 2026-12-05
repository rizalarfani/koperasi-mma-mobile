import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/components/password_strength_bar.dart';
import '../../../core/components/password_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/create_password_controller.dart';

class CreatePasswordView extends GetView<CreatePasswordController> {
  const CreatePasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StepIndicator(
                currentStep: controller.currentStep,
                totalSteps: controller.totalSteps,
                onBack: controller.back,
              ),
              const SizedBox(height: 42),
              Text(
                'Buat Password',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Buat kata sandi dan PIN untuk akun koperasi Anda',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 25),
              PasswordTextField(
                label: 'Password Baru',
                hint: 'Masukan password baru',
                controller: controller.passwordController,
                onChanged: controller.onPasswordChanged,
                textInputAction: TextInputAction.next,
              ),
              // Kekuatan password tampil tepat di bawah kolom yang sedang diisi.
              const SizedBox(height: 12),
              Obx(() => PasswordStrengthBar(score: controller.strength.value)),
              const SizedBox(height: 20),
              PasswordTextField(
                label: 'Konfirmasi Password Baru',
                hint: 'Masukan password baru',
                controller: controller.confirmController,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 20),
              PasswordTextField(
                label: 'PIN',
                hint: 'Masukan ${AppConstants.pinLength} digit PIN',
                controller: controller.pinController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(AppConstants.pinLength),
                ],
              ),
              const SizedBox(height: 54),
              QuickButton(
                text: 'Selanjutnya',
                onPressed: controller.next,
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
