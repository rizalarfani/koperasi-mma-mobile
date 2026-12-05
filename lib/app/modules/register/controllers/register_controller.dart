import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/registration_service.dart';
import '../dto/register_dto.dart';
import '../models/registration_data.dart';

/// Langkah 1 registrasi: data awal → `POST /auth/register` (OTP dikirim ke email).
class RegisterController extends GetxController {
  final RegistrationService service;

  RegisterController({required this.service});

  static const int totalSteps = AppConstants.registerTotalSteps;
  final currentStep = 1.obs;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final nipyController = TextEditingController();

  /// Pesan validasi server per field (`nama_lengkap`, `email`, `nipy`).
  final fieldErrors = <String, String>{}.obs;

  void back() => Get.back();

  /// Hapus pesan galat satu field saat pengguna mulai mengetik lagi.
  void clearError(String field) {
    if (fieldErrors.containsKey(field)) fieldErrors.remove(field);
  }

  Future<void> sendOtp() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final nipy = nipyController.text.trim();

    if (name.isEmpty || email.isEmpty || nipy.isEmpty) {
      AppUtils.showWarning(
        'Data belum lengkap',
        'Nama lengkap, email, dan NIPY wajib diisi.',
      );
      return;
    }
    if (!AppUtils.isEmail(email)) {
      AppUtils.showWarning(
        'Email tidak valid',
        'Periksa penulisan email Anda.',
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    fieldErrors.clear();
    final sent = await AppUtils.runWithLoading<bool>(
      () async {
        try {
          await service.startRegistration(
            RegisterDto(nipy: nipy, namaLengkap: name, email: email),
          );
          return true;
        } on ApiException catch (e) {
          fieldErrors.assignAll(e.fieldErrors); // tampil di bawah kolom terkait
          rethrow;
        }
      },
      message: 'Mengirim kode OTP...',
      errorTitle: 'Gagal mengirim kode',
    );
    if (sent != true) return;

    Get.toNamed(
      AppRoutes.otp,
      arguments: RegistrationData(name: name, email: email, nipy: nipy),
    );
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    nipyController.dispose();
    super.onClose();
  }
}
