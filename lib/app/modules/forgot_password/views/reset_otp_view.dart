import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/centered_header.dart';
import '../../../core/components/otp_input.dart';
import '../../../core/components/otp_widgets.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/reset_otp_controller.dart';

class ResetOtpView extends GetView<ResetOtpController> {
  const ResetOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 68, 20, 24),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: CenteredHeader(
                  title: 'Verifikasi Email',
                  subtitle:
                      'Masukan kode OTP yang telah dikirim\nke email anda ${controller.maskedEmail}',
                ),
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
                text: 'Verifikasi OTP',
                onPressed: controller.verify,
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
