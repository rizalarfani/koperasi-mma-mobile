import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/otp_timer_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';

class ResetOtpController extends GetxController with OtpTimerMixin {
  final AuthService service;

  ResetOtpController({required this.service});

  final otpController = TextEditingController();
  final otpFocusNode = FocusNode();

  /// Email dari halaman reset password; ditampilkan dalam bentuk ter-mask.
  late final String email;
  late final String maskedEmail;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    email = args is String ? args : '';
    maskedEmail = _maskEmail(email);
    startOtpTimer();
  }

  /// Kirim ulang kode. Server menjawab sukses walau permintaan terakhir
  /// < 60 detik (tidak mengirim ulang), jadi hitung mundur selalu diulang.
  Future<void> resend() async {
    if (email.isEmpty) return _sessionLost();
    final sent = await AppUtils.runWithLoading<bool>(
      () async {
        await service.requestPasswordReset(email);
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

  /// `POST /auth/forgot-password/verify` → `reset_token`, dibawa ke layar
  /// password baru lewat `Get.arguments` (hanya di memori).
  Future<void> verify() async {
    if (email.isEmpty) return _sessionLost();
    final otp = otpController.text.trim();
    if (otp.length != 6) {
      AppUtils.showWarning('Kode belum lengkap', 'Kode OTP harus 6 digit.');
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final token = await AppUtils.runWithLoading<String>(
      () => service.verifyPasswordResetOtp(email: email, otp: otp),
      message: 'Memverifikasi kode...',
      errorTitle: 'Verifikasi gagal',
    );
    if (token == null) return;

    Get.toNamed(AppRoutes.newPassword, arguments: token);
  }

  void _sessionLost() {
    AppUtils.showWarning(
      'Sesi tidak ditemukan',
      'Silakan ulangi dari halaman lupa password.',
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
