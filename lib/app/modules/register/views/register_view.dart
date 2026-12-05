import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/info_alert.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/register_controller.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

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
              Obx(
                () => StepIndicator(
                  currentStep: controller.currentStep.value,
                  totalSteps: RegisterController.totalSteps,
                  onBack: controller.back,
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Data Awal',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Masukan data awal untuk verifikasi\nkepegawaian',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 28),
              Obx(
                () => CustomTextField(
                  label: 'Nama Lengkap',
                  hint: 'Masukan nama lengkap',
                  controller: controller.nameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  errorText: controller.fieldErrors['nama_lengkap'],
                  onChanged: (_) => controller.clearError('nama_lengkap'),
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'Email',
                  hint: 'Masukan email aktif',
                  controller: controller.emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  errorText: controller.fieldErrors['email'],
                  onChanged: (_) => controller.clearError('email'),
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'NIPY',
                  hint: 'Masukan NIPY',
                  controller: controller.nipyController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  errorText: controller.fieldErrors['nipy'],
                  onChanged: (_) => controller.clearError('nipy'),
                ),
              ),
              const SizedBox(height: 20),
              const InfoAlert(
                message:
                    'Pastikan NIPY anda terdaftar disistem PSDM\nUniversitas Harkat Negeri',
              ),
              const SizedBox(height: 56),
              QuickButton(
                text: 'Kirim kode OTP',
                onPressed: controller.sendOtp,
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
