import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/custom_dropdown_field.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/radio_option.dart';
import '../../../core/components/step_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/complete_profile_controller.dart';

class CompleteProfileView extends GetView<CompleteProfileController> {
  const CompleteProfileView({super.key});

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
                'Lengkapi Profil',
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Silahkan lengkapi data profil Anda',
                style: AppTextStyles.poppinsBody,
              ),
              const SizedBox(height: 28),
              CustomTextField(
                label: 'Nama Lengkap',
                hint: 'Nama lengkap',
                controller: controller.nameController,
                enabled: false,
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'Nomor Induk Kependudukan',
                  hint: 'Masukan NIK',
                  controller: controller.nikController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  errorText: controller.fieldErrors['nik'],
                  onChanged: (_) => controller.clearError('nik'),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Jenis Kelamin',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 16 / 12,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => Row(
                  children: [
                    RadioOption(
                      label: 'Laki-laki',
                      selected: controller.gender.value == Gender.male,
                      onTap: () => controller.selectGender(Gender.male),
                    ),
                    const SizedBox(width: 40),
                    RadioOption(
                      label: 'Perempuan',
                      selected: controller.gender.value == Gender.female,
                      onTap: () => controller.selectGender(Gender.female),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomDropdownField(
                  label: 'Departemen',
                  hint: 'Pilih Departemen',
                  items: controller.departments,
                  value: controller.department.value,
                  onChanged: controller.selectDepartment,
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => CustomTextField(
                  label: 'Alamat Lengkap',
                  hint: 'Masukan alamat lengkap',
                  controller: controller.addressController,
                  multilineHeight: 120,
                  errorText: controller.fieldErrors['alamat'],
                  onChanged: (_) => controller.clearError('alamat'),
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
