import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/otp_timer_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/registration_service.dart';
import '../models/registration_data.dart';

/// Langkah 2 registrasi: verifikasi OTP → `registration_token`.
class OtpController extends GetxController with OtpTimerMixin {
  final RegistrationService service;

  OtpController({required this.service});

  final currentStep = 2;
  final totalSteps = AppConstants.registerTotalSteps;

  final otpController = TextEditingController();
  final otpFocusNode = FocusNode();

  /// Data dari halaman register; email di-mask untuk ditampilkan.
  late final RegistrationData data;
  late final String maskedEmail;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    data = args is RegistrationData ? args : const RegistrationData();
    maskedEmail = _maskEmail(data.email);
    startOtpTimer();
  }

  void back() => Get.back();

  /// Kirim ulang kode. Server membatasi 3 kali dan jeda 60 detik; pesan
  /// penolakannya sudah siap tampil. Hitung mundur dimulai ulang hanya
  /// bila kode baru benar-benar terkirim.
  Future<void> resend() async {
    final sent = await AppUtils.runWithLoading<bool>(
      () async {
        await service.resendRegistrationOtp(data.email);
        return true;
      },
      message: 'Mengirim kode OTP...',
      errorTitle: 'Gagal mengirim ulang',
    );
    if (sent != true) return;

    otpController.clear();
    startOtpTimer();
    AppUtils.showSuccess('Kode OTP baru telah dikirim ke email Anda.');
  }

  Future<void> next() async {
    final otp = otpController.text.trim();
    if (otp.length != 6) {
      AppUtils.showWarning('Kode belum lengkap', 'Kode OTP harus 6 digit.');
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final token = await AppUtils.runWithLoading<String>(
      () => service.verifyRegistrationOtp(email: data.email, otp: otp),
      message: 'Memverifikasi kode...',
      errorTitle: 'Verifikasi gagal',
    );
    if (token == null) return;

    Get.toNamed(
      AppRoutes.createPassword,
      arguments: data.copyWith(registrationToken: token),
    );
  }

  String _maskEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return 'bast******@mail.com';
    final name = email.substring(0, at);
    final visible = name.length >= 4 ? 4 : name.length;
    return '${name.substring(0, visible)}******${email.substring(at)}';
  }

  @override
  void onClose() {
    stopOtpTimer();
    otpController.dispose();
    otpFocusNode.dispose();
    super.onClose();
  }
}
