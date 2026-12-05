import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_constants.dart';
import '../errors/api_exception.dart';
import 'app_utils.dart';

/// Logika bersama aksi yang disahkan dengan PIN transaksi. PIN hanya hidup di
/// kolom input: tidak disimpan, tidak di-log.
mixin PinConfirmMixin on GetxController {
  final pinC = TextEditingController();
  final pinError = RxnString();

  void onPinChanged(String _) => pinError.value = null;

  /// `true` bila PIN tepat 6 digit angka; selain itu mengisi [pinError].
  bool validatePin() {
    final ok = RegExp('^\\d{${AppConstants.pinLength}}\$').hasMatch(pinC.text);
    pinError.value = ok
        ? null
        : 'PIN harus ${AppConstants.pinLength} digit angka.';
    return ok;
  }

  /// Menjalankan [action] dengan overlay loading. Galat PIN (401 atau pesan
  /// yang menyebut PIN) tampil di kolom PIN, lalu PIN dikosongkan.
  Future<T?> runPinAction<T>(
    Future<T> Function() action, {
    required String message,
    required String errorTitle,
  }) => AppUtils.runWithLoading(
    () async {
      try {
        return await action();
      } on ApiException catch (e) {
        if (e.isUnauthorized || _mentionsPin(e)) {
          pinError.value = e.message;
          pinC.clear();
        }
        rethrow;
      }
    },
    message: message,
    errorTitle: errorTitle,
  );

  /// Kata "PIN" utuh (bukan bagian dari "pinjaman").
  static bool _mentionsPin(ApiException e) =>
      RegExp(r'\bpin\b', caseSensitive: false).hasMatch(e.message);

  @override
  void onClose() {
    pinC.dispose();
    super.onClose();
  }
}
