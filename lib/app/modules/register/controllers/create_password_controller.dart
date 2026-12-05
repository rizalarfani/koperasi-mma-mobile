import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/registration_service.dart';
import '../dto/register_password_dto.dart';
import '../models/registration_data.dart';
import '../utils/registration_guard.dart';

/// Langkah 3 registrasi: `POST /auth/register/password`.
class CreatePasswordController extends GetxController {
  final RegistrationService service;

  CreatePasswordController({required this.service});

  final currentStep = 3;
  final totalSteps = AppConstants.registerTotalSteps;

  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final pinController = TextEditingController();

  /// Skor kekuatan password 0–4.
  final strength = 0.obs;

  late final RegistrationData data;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    data = args is RegistrationData ? args : const RegistrationData();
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

  void back() => Get.back();

  Future<void> next() async {
    if (!ensureRegistrationSession(data)) return;

    final password = passwordController.text;
    final confirm = confirmController.text;
    final pin = pinController.text;
    if (password.isEmpty || confirm.isEmpty || pin.isEmpty) {
      AppUtils.showWarning(
        'Data belum lengkap',
        'Password, konfirmasi password, dan PIN wajib diisi.',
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

    if (!RegExp('^\\d{${AppConstants.pinLength}}\$').hasMatch(pin)) {
      AppUtils.showWarning(
        'PIN tidak valid',
        'PIN harus tepat ${AppConstants.pinLength} digit angka.',
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final saved = await AppUtils.runWithLoading<bool>(
      () async {
        await service.setRegistrationPassword(
          RegisterPasswordDto(
            registrationToken: data.registrationToken,
            password: password,
            pin: pin,
          ),
        );
        return true;
      },
      message: 'Menyimpan password...',
      errorTitle: 'Gagal menyimpan password',
    );
    if (saved != true) return;

    Get.toNamed(AppRoutes.completeProfile, arguments: data);
  }

  @override
  void onClose() {
    passwordController.dispose();
    confirmController.dispose();
    pinController.dispose();
    super.onClose();
  }
}
