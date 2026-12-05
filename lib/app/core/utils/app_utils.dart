import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';

import '../errors/api_exception.dart';
import '../theme/app_colors.dart';
import 'dialog_utils.dart';

class AppUtils {
  // ------------------------------------------------------- Loading aksi

  /// Overlay baru muncul bila aksi belum selesai dalam waktu ini
  /// (aksi cepat tidak membuat layar berkedip).
  static Duration loadingDelay = const Duration(milliseconds: 200);

  /// Setelah tampil, overlay bertahan minimal selama ini.
  static Duration minLoadingDuration = const Duration(milliseconds: 400);

  static bool _busy = false;

  /// true selama [runWithLoading] sedang berjalan.
  static bool get isBusy => _busy;

  /// Menjalankan aksi simpan/kirim dengan overlay loading yang memblokir
  /// layar.
  ///
  /// - Overlay ditutup **sebelum** error ditampilkan atau navigasi dilakukan.
  /// - Error → toast merah (`ApiException.message`) dan hasilnya `null`.
  /// - Klik ganda: bila masih ada aksi berjalan, panggilan baru diabaikan
  ///   (hasilnya `null`, tanpa toast). Cek [isBusy] bila itu perlu dibedakan.
  /// - Untuk aksi `void`, kembalikan nilai non-null (mis. `true`) agar
  ///   keberhasilan bisa dibedakan dari `null`.
  static Future<T?> runWithLoading<T>(
    Future<T> Function() action, {
    String message = 'Memproses...',
    String errorTitle = 'Gagal',
  }) async {
    if (_busy) return null;
    _busy = true;

    Future<void>? minShown;
    final showTimer = Timer(loadingDelay, () {
      DialogUtils.showLoading(message: message);
      minShown = Future<void>.delayed(minLoadingDuration);
    });

    T? result;
    Object? error;
    var failed = false;
    try {
      result = await action();
    } catch (e) {
      failed = true;
      error = e;
    }

    showTimer.cancel();
    if (minShown != null) await minShown;
    DialogUtils.hideLoading();
    _busy = false;

    if (failed) {
      showError(error!, title: errorTitle);
      return null;
    }
    return result;
  }

  // ----------------------------------------------------------- Format

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// `2026-09-27` → `27 Sep 2026`. `null` → `-`.
  static String formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.day} ${_bulan[date.month - 1]} ${date.year}';
  }

  static const _bulanPenuh = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  /// `2026-09-27 19:05` → `27 Sep 2026, 19:05`. `null` → `-`.
  static String formatDateTime(DateTime? date) {
    if (date == null) return '-';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${formatDate(date)}, ${two(date.hour)}:${two(date.minute)}';
  }

  /// `2026-09-27` → `September 2026`. `null` → `Tanggal tidak diketahui`.
  static String formatMonthYear(DateTime? date) => date == null
      ? 'Tanggal tidak diketahui'
      : '${_bulanPenuh[date.month - 1]} ${date.year}';

  /// `1800000` → `Rp. 1.800.000`. `null` → `-`. Pecahan dibulatkan; negatif
  /// diberi tanda minus di depan.
  static String formatRupiah(num? value) {
    if (value == null) return '-';
    final rounded = value.round();
    final digits = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${rounded < 0 ? '-' : ''}Rp. $buf';
  }

  /// Teks kosong / `null` ditampilkan sebagai `-`.
  static String orDash(String? value) =>
      (value == null || value.trim().isEmpty) ? '-' : value;

  // ------------------------------------------------------------- Toast
  //
  // Semua notifikasi singkat memakai `fluttertoast` lewat tiga fungsi di
  // bawah ini (jangan memanggil `Get.snackbar` atau `Fluttertoast` langsung).
  // Toast tidak butuh BuildContext, jadi aman dipanggil dari mana saja.
  //
  // Catatan platform: Android 12+ membatasi toast bawaan sistem (sukses)
  // maksimal 2 baris, jadi pesan sukses dijaga singkat.

  /// Toast sukses: gaya bawaan plugin (hitam), tanpa warna khusus.
  static void showSuccess(
    String message, {
    String title = 'Berhasil',
    Duration duration = const Duration(seconds: 3),
  }) {
    _toast(_compose(title, message), duration: duration);
  }

  /// Toast error (merah). [error] bisa `ApiException` (pesan dipakai apa
  /// adanya) atau error lain (pesan generik).
  static void showError(Object error, {String title = 'Gagal'}) {
    final message = error is ApiException
        ? error.message
        : 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
    _toast(
      _compose(title, message),
      backgroundColor: AppColors.error,
      duration: _longDuration,
    );
  }

  /// Toast peringatan (oranye): validasi input, aksi yang belum bisa
  /// dilakukan, dsb.
  static void showWarning(String title, String message) {
    _toast(
      _compose(title, message),
      backgroundColor: AppColors.warning,
      duration: _longDuration,
    );
  }

  /// Toast dengan teks lebih panjang bertahan lebih lama.
  static const _longDuration = Duration(seconds: 4);

  /// Judul di baris pertama, pesan di baris kedua.
  static String _compose(String title, String message) =>
      title.trim().isEmpty ? message : '$title\n$message';

  /// Toast baru menggantikan yang sedang tampil (tidak antre). Kegagalan
  /// menampilkan toast (mis. plugin tidak tersedia di tes) tidak pernah boleh
  /// mengganggu alur aplikasi.
  static void _toast(
    String text, {
    Color? backgroundColor,
    Duration duration = const Duration(seconds: 3),
  }) {
    unawaited(() async {
      try {
        await Fluttertoast.cancel();
        await Fluttertoast.showToast(
          msg: text,
          toastLength:
              duration > const Duration(seconds: 3) ? Toast.LENGTH_LONG : Toast.LENGTH_SHORT,
          timeInSecForIosWeb: duration.inSeconds,
          gravity: ToastGravity.BOTTOM,
          // Tanpa warna = gaya bawaan (hitam). Warna hanya untuk error/peringatan.
          backgroundColor: backgroundColor,
          textColor: backgroundColor == null ? null : Colors.white,
        );
      } catch (_) {}
    }());
  }

  static bool isEmail(String s) => GetUtils.isEmail(s);
  static bool isPhoneNumber(String s) => GetUtils.isPhoneNumber(s);
  static bool isDateTime(String s) => GetUtils.isDateTime(s);
  static bool isMD5(String s) => GetUtils.isMD5(s);
  static bool isSHA1(String s) => GetUtils.isSHA1(s);
  static bool isSHA256(String s) => GetUtils.isSHA256(s);
  static bool isBinary(String s) => GetUtils.isBinary(s);
  static bool isIPv4(String s) => GetUtils.isIPv4(s);
  static bool isIPv6(String s) => GetUtils.isIPv6(s);
  static bool isHexadecimal(String s) => GetUtils.isHexadecimal(s);
  static bool isPalindrom(String s) => GetUtils.isPalindrom(s);
  static bool isPassport(String s) => GetUtils.isPassport(s);
  static bool isCurrency(String s) => GetUtils.isCurrency(s);
  static bool isCpf(String s) => GetUtils.isCpf(s);
  static bool isCnpj(String s) => GetUtils.isCnpj(s);
  static bool isCaseInsensitiveContains(String a, String b) => GetUtils.isCaseInsensitiveContains(a, b);
  static bool isCaseInsensitiveContainsAny(String a, String b) => GetUtils.isCaseInsensitiveContainsAny(a, b);
  static String? capitalize(String s) => GetUtils.capitalize(s);
  static String? capitalizeFirst(String s) => GetUtils.capitalizeFirst(s);
  static String removeAllWhitespace(String s) => GetUtils.removeAllWhitespace(s);
  static String? camelCase(String s) => GetUtils.camelCase(s);
  static String? paramCase(String s) => GetUtils.paramCase(s);
  static String numericOnly(String s, {bool firstWordOnly = false}) => GetUtils.numericOnly(s, firstWordOnly: firstWordOnly);
  static bool isNull(dynamic value) => GetUtils.isNull(value);
  static bool isNullOrBlank(dynamic value) => GetUtils.isNullOrBlank(value) ?? true;
  static bool isBlank(dynamic value) => GetUtils.isBlank(value) ?? true;
  static bool isLengthAh(dynamic value, int length) => GetUtils.isLengthEqualTo(value, length);
  static bool hasMatch(String? value, String pattern) => GetUtils.hasMatch(value, pattern);
  static bool isImage(String path) => GetUtils.isImage(path);
  static bool isAudio(String path) => GetUtils.isAudio(path);
  static bool isVideo(String path) => GetUtils.isVideo(path);
  static bool isTxt(String path) => GetUtils.isTxt(path);
  static bool isExcel(String path) => GetUtils.isExcel(path);
  static bool isPPT(String path) => GetUtils.isPPT(path);
  static bool isAPK(String path) => GetUtils.isAPK(path);
  static bool isPDF(String path) => GetUtils.isPDF(path);
  static bool isHTML(String path) => GetUtils.isHTML(path);
}
