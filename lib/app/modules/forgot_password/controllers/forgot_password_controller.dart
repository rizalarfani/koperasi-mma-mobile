import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';

/// Langkah 1 lupa password: `POST /auth/forgot-password` (kirim OTP).
class ForgotPasswordController extends GetxController {
  final AuthService service;

  ForgotPasswordController({required this.service});

  final emailController = TextEditingController();

  /// true bila dibuka dari Keamanan (anggota sedang login), dengan email
  /// anggota sebagai argumen.
  bool openedFromSecurity = false;

  @override
  void onInit() {
    super.onInit();
    final email = Get.arguments;
    if (email is String && email.isNotEmpty) {
      openedFromSecurity = true;
      emailController.text = email;
    }
  }

  Future<void> verifyEmail() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      AppUtils.showWarning('Email belum diisi', 'Masukkan email Anda.');
      return;
    }
    if (!AppUtils.isEmail(email)) {
      AppUtils.showWarning('Email tidak valid', 'Periksa format email Anda.');
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final sent = await AppUtils.runWithLoading<bool>(
      () async {
        await service.requestPasswordReset(email);
        return true;
      },
      message: 'Mengirim kode OTP...',
      errorTitle: 'Gagal mengirim kode',
    );
    if (sent != true) return;

    Get.toNamed(AppRoutes.resetOtp, arguments: email);
  }

  void backToLogin() => Get.back();

  @override
  void onClose() {
    emailController.dispose();
    super.onClose();
  }
}
