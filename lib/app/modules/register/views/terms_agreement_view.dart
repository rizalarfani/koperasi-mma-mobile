import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_checkbox.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/signature_pad.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/terms_agreement_controller.dart';

class TermsAgreementView extends GetView<TermsAgreementController> {
  const TermsAgreementView({super.key});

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
                'Persetujuan Keanggotaan',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Baca dan setujui ketentuan berikut untuk melanjutkan',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 40),
              Obx(
                () => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: AppCheckbox(
                        value: controller.agreed.value,
                        onChanged: controller.toggleAgreed,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Saya menyetujui syarat dan ketentuan Keanggotaan Koperasi',
                        style: AppTextStyles.poppinsBody,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 30, top: 10),
                child: Obx(() {
                  if (controller.isLoadingTerms.value) {
                    return const AppShimmer(
                      child: ShimmerBox(width: 90, height: 14),
                    );
                  }
                  if (controller.terms.value == null) {
                    return Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: controller.loadTerms,
                        child: Text(
                          '${controller.termsError.value ?? 'Gagal memuat.'} Coba lagi',
                          style: AppTextStyles.poppinsBody.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    );
                  }
                  return Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: controller.openTerms,
                      child: Text(
                        'Lihat detail',
                        style: AppTextStyles.poppinsBody.copyWith(
                          color: AppColors.primary,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.primary,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),
              Obx(
                () => SignaturePad(
                  controller: controller.signatureController,
                  hasSignature: controller.hasSignature.value,
                  onClear: controller.clearSignature,
                ),
              ),
              const SizedBox(height: 56),
              Obx(
                () => QuickButton(
                  text: 'Kirim Pendaftaran',
                  onPressed: controller.canSubmit ? controller.submit : null,
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.surface,
                  borderRadius: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
