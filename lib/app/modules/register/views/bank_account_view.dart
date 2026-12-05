import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/file_upload_box.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/bank_account_controller.dart';

class BankAccountView extends GetView<BankAccountController> {
  const BankAccountView({super.key});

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
                'Data Rekening',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Silahkan lengkapi data rekening Anda',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 28),
              CustomTextField(
                label: 'Nama Bank',
                hint: 'Cari Nama Bank . . .',
                controller: controller.bankController,
                readOnly: true,
                onTap: controller.openBankPicker,
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'Nomor Rekening',
                  hint: 'Masukan Nomor Rekening',
                  controller: controller.accountController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  errorText: controller.fieldErrors['no_rekening'],
                  onChanged: (_) => controller.clearError('no_rekening'),
                ),
              ),
              const SizedBox(height: 20),
              Text('Upload Dokumen', style: AppTextStyles.poppinsBodyLarge),
              const SizedBox(height: 6),
              Text(
                'Format file JPG/JPEG/PNG, Max Size 1 MB',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textPlaceholder,
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => FileUploadBox(
                  label: 'Foto KTP',
                  placeholder: 'Upload Foto KTP',
                  bytes: controller.ktpBytes.value,
                  onTap: controller.pickKtp,
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => FileUploadBox(
                  label: 'Selfi dengan KTP',
                  placeholder: 'Upload Foto Selfi KTP',
                  bytes: controller.selfieBytes.value,
                  onTap: controller.pickSelfie,
                ),
              ),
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
