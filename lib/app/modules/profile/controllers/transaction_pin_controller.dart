import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/user_service.dart';

/// Atur atau ubah PIN transaksi (`PUT /users/pin`).
///
/// Kolom PIN lama boleh kosong: API tidak memberi tahu apakah anggota sudah
/// punya PIN, jadi server yang meminta PIN lama bila memang sudah ada.
class TransactionPinController extends GetxController {
  TransactionPinController({required this.service});

  final UserService service;

  final oldPinC = TextEditingController();
  final newPinC = TextEditingController();
  final confirmC = TextEditingController();

  final oldPinError = RxnString();
  final newPinError = RxnString();
  final confirmError = RxnString();

  static final _sixDigits = RegExp('^\\d{${AppConstants.pinLength}}\$');
  static const _format = 'PIN harus ${AppConstants.pinLength} digit angka.';

  /// Validasi lokal; `true` bila boleh dikirim. Tidak ada request bila gagal.
  bool _validate() {
    oldPinError.value = null;
    newPinError.value = null;
    confirmError.value = null;
    var ok = true;
    if (oldPinC.text.isNotEmpty && !_sixDigits.hasMatch(oldPinC.text)) {
      oldPinError.value = _format;
      ok = false;
    }
    if (!_sixDigits.hasMatch(newPinC.text)) {
      newPinError.value = _format;
      ok = false;
    }
    if (confirmC.text != newPinC.text || confirmC.text.isEmpty) {
      confirmError.value = 'Ulangi PIN baru dengan angka yang sama.';
      ok = false;
    }
    return ok;
  }

  Future<void> save() async {
    if (!_validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final saved = await AppUtils.runWithLoading<bool>(
      () async {
        try {
          await service.setPin(newPinC.text, oldPin: oldPinC.text);
          return true;
        } on ApiException catch (e) {
          _showServerError(e);
          rethrow;
        }
      },
      message: 'Menyimpan PIN...',
      errorTitle: 'PIN belum disimpan',
    );
    if (saved != true) return;

    oldPinC.clear(); // PIN tidak disimpan lebih lama dari yang perlu
    newPinC.clear();
    confirmC.clear();
    // `true` memberi tahu pemanggil (mis. lembar pengajuan) bahwa PIN siap.
    Get.back(result: true);
    AppUtils.showSuccess('PIN transaksi disimpan');
  }

  void _showServerError(ApiException e) {
    if (e.fieldErrors.isNotEmpty) {
      oldPinError.value = e.fieldErrors['old_pin'];
      newPinError.value = e.fieldErrors['pin'];
    } else if (e.message.contains('PIN lama')) {
      oldPinError.value = e.message;
      oldPinC.clear();
    }
  }

  @override
  void onClose() {
    oldPinC.dispose();
    newPinC.dispose();
    confirmC.dispose();
    super.onClose();
  }
}
