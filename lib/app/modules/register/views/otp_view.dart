import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/otp_input.dart';
import '../../../core/components/otp_widgets.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/otp_controller.dart';

class OtpView extends GetView<OtpController> {
  const OtpView({super.key});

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
              const SizedBox(height: 40),
              Text(
                'Verifikasi Email',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Masukan kode OTP yang telah dikirim\nke email anda ${controller.maskedEmail}',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 28),
              OtpInput(
                controller: controller.otpController,
                focusNode: controller.otpFocusNode,
              ),
              const SizedBox(height: 20),
              OtpCountdown(text: () => controller.countdownText),
              const SizedBox(height: 76),
              OtpResend(onTap: controller.resend),
              const SizedBox(height: 56),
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
