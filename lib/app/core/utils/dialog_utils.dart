import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../components/loading_overlay.dart';

class DialogUtils {
  DialogUtils._();

  static bool _loadingOpen = false;
  static int _token = 0;

  /// Menampilkan overlay loading yang memblokir layar.
  ///
  /// Umumnya dipanggil lewat `AppUtils.runWithLoading`, bukan langsung.
  static void showLoading({String? message}) {
    // Flag basi (route sudah dihapus, mis. oleh `Get.offAllNamed`) diabaikan.
    if (_loadingOpen && (Get.isDialogOpen ?? false)) return;
    _loadingOpen = true;
    final token = ++_token;
    Get.dialog<void>(
      AppLoadingDialog(message: message),
      barrierDismissible: false,
      barrierColor: const Color(0x661E1019), // sama dengan bottom sheet
    ).whenComplete(() {
      // Dialog lama bisa selesai terlambat (route dihapus); jangan sampai
      // mereset flag milik dialog yang lebih baru.
      if (token == _token) _loadingOpen = false;
    });
  }

  /// Menutup overlay loading. Aman dipanggil berulang; tidak menutup dialog
  /// atau halaman lain.
  static void hideLoading() {
    if (!_loadingOpen) return;
    _loadingOpen = false;
    if (Get.isDialogOpen ?? false) Get.back<void>();
  }

  static bool get isLoadingOpen => _loadingOpen;
}
