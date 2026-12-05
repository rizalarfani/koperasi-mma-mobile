import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/auth_service.dart';
import '../../../services/session_service.dart';
import '../../../routes/app_pages.dart';
import '../dto/login_dto.dart';

class LoginController extends GetxController {
  final AuthService service;
  final SessionService session;

  LoginController({required this.service, required this.session});

  final identifierController = TextEditingController();
  final passwordController = TextEditingController();

  final isPasswordHidden = true.obs;
  final rememberMe = true.obs;

  void togglePasswordVisibility() => isPasswordHidden.toggle();

  void toggleRememberMe(bool? value) => rememberMe.value = value ?? false;

  Future<void> login() async {
    final identifier = identifierController.text.trim();
    final password = passwordController.text;
    if (identifier.isEmpty || password.isEmpty) {
      AppUtils.showWarning(
        'Data belum lengkap',
        'NIPY / Email dan password wajib diisi.',
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final user = await AppUtils.runWithLoading(
      () => service.login(
        LoginDto(
          identifier: identifier,
          password: password,
          remember: rememberMe.value,
        ),
      ),
      message: 'Memproses login...',
      errorTitle: 'Login gagal',
    );
    if (user != null) {
      session.clear(); // buang profil akun sebelumnya (jika ada)
      Get.offAllNamed(AppRoutes.home);
    }
  }

  void forgotPassword() {
    Get.toNamed(AppRoutes.forgotPassword);
  }

  void goToRegister() {
    Get.toNamed(AppRoutes.register);
  }

  @override
  void onClose() {
    identifierController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
