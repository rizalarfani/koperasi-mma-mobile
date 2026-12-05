import 'dart:async';
import 'package:get/get.dart';

/// Hitung mundur masa berlaku OTP (05:00) yang dipakai bersama oleh
/// halaman OTP registrasi dan OTP reset password.
mixin OtpTimerMixin on GetxController {
  static const int expirySeconds = 300;

  final secondsLeft = expirySeconds.obs;
  Timer? _otpTimer;

  String get countdownText {
    final s = secondsLeft.value;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  void startOtpTimer() {
    _otpTimer?.cancel();
    secondsLeft.value = expirySeconds;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsLeft.value <= 0) {
        t.cancel();
      } else {
        secondsLeft.value--;
      }
    });
  }

  void stopOtpTimer() => _otpTimer?.cancel();
}
