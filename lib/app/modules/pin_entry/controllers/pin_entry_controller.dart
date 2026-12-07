import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../models/pin_request.dart';

/// Layar PIN transaksi bergaya aplikasi bank: keypad sendiri, kirim otomatis
/// pada digit terakhir.
///
/// - PIN salah / belum diatur → pesan di bawah titik, titik dikosongkan,
///   tetap di layar.
/// - Galat lain → toast, layar ditutup dengan hasil `null`.
/// - Sukses → layar ditutup dengan hasil [PinRequest.submit].
class PinEntryController extends GetxController {
  PinEntryController({required this.request});

  final PinRequest<dynamic> request;

  /// Pesan server bila anggota belum punya PIN.
  static const pinNotSetMarker = 'PIN belum diatur';

  /// Membuka layar PIN. Hasil aksi bila sukses; `null` bila dibatalkan atau
  /// gagal karena hal selain PIN (galatnya sudah ditampilkan).
  static Future<T?> open<T>(PinRequest<T> request) async {
    final result = await Get.toNamed(AppRoutes.pinEntry, arguments: request);
    return result is T ? result : null;
  }

  // PIN hanya di sini, tidak diekspos; tampilan cukup tahu jumlah digitnya.
  String _pin = '';

  /// Jumlah digit yang sudah diketik (untuk titik).
  final filled = 0.obs;
  final error = RxnString();

  /// Naik setiap kali PIN ditolak; tampilan menggetarkan titik.
  final shakes = 0.obs;

  final isSubmitting = false.obs;

  bool get pinNotSet => error.value?.contains(pinNotSetMarker) ?? false;

  void addDigit(int digit) {
    if (isSubmitting.value || _pin.length >= AppConstants.pinLength) return;
    if (digit < 0 || digit > 9) return;
    error.value = null;
    _pin += '$digit';
    filled.value = _pin.length;
    if (_pin.length == AppConstants.pinLength) submit();
  }

  void removeDigit() {
    if (isSubmitting.value || _pin.isEmpty) return;
    _pin = _pin.substring(0, _pin.length - 1);
    filled.value = _pin.length;
  }

  void _clear() {
    _pin = '';
    filled.value = 0;
  }

  /// Galat yang menyangkut PIN: 401, atau pesan yang menyebut kata "PIN"
  /// utuh (bukan bagian dari "pinjaman").
  static bool isPinError(ApiException e) =>
      e.isUnauthorized ||
      RegExp(r'\bpin\b', caseSensitive: false).hasMatch(e.message);

  Future<void> submit() async {
    if (isSubmitting.value || _pin.length != AppConstants.pinLength) return;
    isSubmitting.value = true;
    final pin = _pin;
    _pin = ''; // PIN tidak disimpan lebih lama dari yang perlu; titik tetap
    // penuh selama mengirim.

    final outcome = await AppUtils.runWithLoading<_Outcome>(
      () async {
        try {
          return _Outcome.done(await request.submit(pin));
        } on ApiException catch (e) {
          // Galat PIN ditampilkan di layar ini saja (tanpa toast).
          if (isPinError(e)) return _Outcome.pinRejected(e.message);
          rethrow;
        }
      },
      message: request.loadingMessage,
      errorTitle: request.errorTitle,
    );
    isSubmitting.value = false;
    _clear();

    if (outcome == null) {
      Get.back<Object?>(); // galat lain: toast sudah tampil
      return;
    }
    final rejected = outcome.pinError;
    if (rejected != null) {
      error.value = rejected;
      shakes.value++;
      return;
    }
    Get.back<Object?>(result: outcome.value);
  }

  /// Membuka layar atur PIN; bila tersimpan, pesan "belum diatur" dihapus.
  Future<void> setupPin() async {
    final done = await Get.toNamed(AppRoutes.transactionPin);
    if (done == true) error.value = null;
  }
}

class _Outcome {
  const _Outcome.done(this.value) : pinError = null;
  const _Outcome.pinRejected(String message) : value = null, pinError = message;

  final Object? value;
  final String? pinError;
}
