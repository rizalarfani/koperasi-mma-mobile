import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
import 'package:koperasi/app/core/utils/app_utils.dart';

import 'helpers/toast_recorder.dart';

/// Notifikasi memakai `fluttertoast`: sukses bergaya bawaan (hitam), error
/// merah, peringatan oranye. Yang diperiksa adalah argumen yang sampai ke
/// sisi native plugin.
void main() {
  late ToastRecorder toasts;

  setUp(() => toasts = ToastRecorder());
  tearDown(() => toasts.dispose());

  // Toast ditampilkan secara asinkron (cancel lalu show).
  Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 20));

  test('showSuccess: gaya bawaan tanpa warna khusus (hitam, bukan hijau)', () async {
    AppUtils.showSuccess('Data berhasil disimpan');
    await flush();

    final t = toasts.toasts.single;
    expect(t.message, 'Berhasil\nData berhasil disimpan');
    expect(t.backgroundColor, isNull, reason: 'tanpa warna = hitam bawaan plugin');
    expect(t.textColor, isNull);
    expect(t.length, 'short');
    expect(t.gravity, 'bottom');
    expect(t.seconds, 3);
  });

  test('showSuccess dengan judul sendiri dan durasi panjang → toast long', () async {
    AppUtils.showSuccess(
      'Akun Anda menunggu verifikasi admin.',
      title: 'Pendaftaran berhasil',
      duration: const Duration(seconds: 5),
    );
    await flush();

    final t = toasts.toasts.single;
    expect(t.message, 'Pendaftaran berhasil\nAkun Anda menunggu verifikasi admin.');
    expect(t.length, 'long');
    expect(t.seconds, 5);
    expect(t.backgroundColor, isNull);
  });

  test('showError(ApiException): merah, teks putih, pesan server apa adanya', () async {
    AppUtils.showError(ApiException(message: 'Kredensial tidak valid'), title: 'Login gagal');
    await flush();

    final t = toasts.toasts.single;
    expect(t.message, 'Login gagal\nKredensial tidak valid');
    expect(t.backgroundColor, AppColors.error.toARGB32());
    expect(t.textColor, Colors.white.toARGB32());
    expect(t.length, 'long');
  });

  test('showError(error lain): pesan generik, tanpa membocorkan detail', () async {
    AppUtils.showError(StateError('rahasia internal'));
    await flush();

    final t = toasts.toasts.single;
    expect(t.message, 'Gagal\nTerjadi kesalahan tak terduga. Silakan coba lagi.');
    expect(t.message, isNot(contains('rahasia')));
    expect(t.backgroundColor, AppColors.error.toARGB32());
  });

  test('showWarning: oranye, teks putih', () async {
    AppUtils.showWarning('Data belum lengkap', 'NIPY wajib diisi.');
    await flush();

    final t = toasts.toasts.single;
    expect(t.message, 'Data belum lengkap\nNIPY wajib diisi.');
    expect(t.backgroundColor, AppColors.warning.toARGB32());
    expect(t.textColor, Colors.white.toARGB32());
    expect(t.length, 'long');
  });

  test('judul kosong → hanya pesan', () async {
    AppUtils.showWarning('  ', 'Hanya pesan.');
    await flush();
    expect(toasts.messages, ['Hanya pesan.']);
  });

  test('toast baru membatalkan yang sedang tampil (tidak antre)', () async {
    AppUtils.showWarning('A', 'satu');
    AppUtils.showWarning('B', 'dua');
    await flush();

    expect(toasts.messages, ['A\nsatu', 'B\ndua']);
    expect(toasts.cancels, 2, reason: 'tiap toast didahului pembatalan toast lama');
  });

  test('plugin tidak tersedia → tidak melempar dan tidak ada galat tak tertangani', () async {
    toasts.dispose(); // sisi native tidak ada: MissingPluginException
    final errors = <Object>[];
    await runZonedGuarded(() async {
      AppUtils.showSuccess('x');
      AppUtils.showError(ApiException(message: 'y'));
      AppUtils.showWarning('t', 'm');
      await flush();
    }, (e, _) => errors.add(e));

    expect(errors, isEmpty);
    toasts = ToastRecorder(); // dipakai tearDown
  });
}
