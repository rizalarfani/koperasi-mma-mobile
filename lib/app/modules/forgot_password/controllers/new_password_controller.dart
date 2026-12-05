import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';
import '../dto/reset_password_dto.dart';

/// Langkah terakhir lupa password: `POST /auth/reset-password`.
class NewPasswordController extends GetxController {
  final AuthService service;

  NewPasswordController({required this.service});

  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  /// Skor kekuatan password 0–4.
  final strength = 0.obs;

  /// `reset_token` dari verifikasi OTP; hanya di memori (tidak disimpan).
  late final String resetToken;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    resetToken = args is String ? args : '';
  }

  void onPasswordChanged(String value) => strength.value = _score(value);

  /// Satu poin untuk tiap kriteria: panjang ≥ 8, huruf besar & kecil,
  /// angka, dan simbol.
  int _score(String p) {
    if (p.isEmpty) return 0;
    var score = 0;
    if (p.length >= 8) score++;
    if (RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p)) score++;
    if (RegExp(r'\d').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    return score == 0 ? 1 : score;
  }

  Future<void> save() async {
    if (resetToken.isEmpty) {
      AppUtils.showWarning(
        'Sesi tidak ditemukan',
        'Silakan ulangi dari halaman lupa password.',
      );
      return;
    }

    final password = passwordController.text;
    final confirm = confirmController.text;
    if (password.isEmpty || confirm.isEmpty) {
      AppUtils.showWarning(
        'Data belum lengkap',
        'Password baru dan konfirmasinya wajib diisi.',
      );
      return;
    }
    if (password.length < AppConstants.minPasswordLength ||
        _score(password) < AppConstants.minPasswordScore) {
      AppUtils.showWarning(
        'Password terlalu lemah',
        'Penuhi minimal ${AppConstants.minPasswordScore} dari 4 kriteria: '
            'panjang 8 karakter, huruf besar dan kecil, angka, simbol.',
      );
      return;
    }
    if (password != confirm) {
      AppUtils.showWarning(
        'Konfirmasi tidak sama',
        'Konfirmasi password harus sama dengan password baru.',
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final saved = await AppUtils.runWithLoading<bool>(
      () async {
        await service.resetPassword(
          ResetPasswordDto(
            resetToken: resetToken,
            password: password,
            confirmPassword: confirm,
          ),
        );
        return true;
      },
      message: 'Menyimpan password...',
      errorTitle: 'Gagal menyimpan password',
    );
    if (saved != true) return;

    // Sesi sudah tidak berlaku: buang halaman sebelumnya.
    Get.offAllNamed(AppRoutes.passwordSuccess);
  }

  @override
  void onClose() {
    passwordController.dispose();
    confirmController.dispose();
    super.onClose();
  }
}
