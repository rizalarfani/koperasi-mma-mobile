import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/pin_confirm_mixin.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../../../services/session_service.dart';
import '../../../services/simpanan_service.dart';
import '../../home/models/saldo_simpanan.dart';
import '../dto/pengajuan_tarik_dto.dart';
import '../models/jenis_simpanan.dart';
import '../utils/sumber_tarik.dart';
import '../views/tarik_dana_view.dart' show TarikConfirmSheet;

/// Form penarikan simpanan: pilih sumber, isi nominal, konfirmasi dengan PIN.
class TarikDanaController extends GetxController with PinConfirmMixin {
  TarikDanaController({
    required this.service,
    required this.session,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final SimpananService service;
  final SessionService session;
  final DateTime Function() _now;

  static const fee = AppConstants.biayaAdminTarik;

  final isLoading = true.obs;
  final error = RxnString();
  final sources = <SumberTarik>[].obs;
  final selected = Rxn<SumberTarik>();

  final amountC = TextEditingController();
  final amount = RxnInt();
  final amountError = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      final results = await Future.wait<Object?>([
        service.getSaldo(),
        service.getJenisSimpanan(),
        // Rekening tujuan harus yang terbaru.
        session.load(force: true),
      ]);
      if (session.profile.value == null) {
        error.value = session.error.value ?? 'Gagal memuat profil.';
        return;
      }
      sources.assignAll(
        sumberTarik(
          (results[0] as SaldoSummary).items,
          results[1] as List<JenisSimpanan>,
        ),
      );
      final month = _now().month;
      selected.value =
          sources.firstWhereOrNull((s) => s.jenis.canWithdrawIn(month)) ??
          sources.firstOrNull;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }

  /// `null` bila anggota belum punya rekening (penarikan ditolak server).
  String? get accountNumber => session.profile.value?.noRekening;

  /// Mis. `Bank Mandiri •••• 3741`.
  String get accountLabel {
    final number = accountNumber;
    if (number == null) return '-';
    final tail = number.length <= 4
        ? number
        : number.substring(number.length - 4);
    return '${session.profile.value?.namaBank ?? 'Rekening'} •••• $tail';
  }

  bool get canWithdrawNow =>
      selected.value?.jenis.canWithdrawIn(_now().month) ?? false;

  /// Perkiraan potongan saldo; `null` sebelum nominal diisi.
  int? get totalDipotong {
    final value = amount.value;
    return value == null ? null : value + fee;
  }

  void select(String? label) {
    final match = sources.firstWhereOrNull((s) => s.jenis.label == label);
    if (match == null) return;
    selected.value = match;
    amountError.value = null;
  }

  void onAmountChanged(String text) {
    amount.value = RupiahInputFormatter.parse(text);
    amountError.value = null;
  }

  /// Validasi lokal; `true` bila boleh dilanjutkan. Server tetap memeriksa.
  bool validateAmount() {
    amountError.value = _amountProblem();
    return amountError.value == null;
  }

  String? _amountProblem() {
    final source = selected.value;
    if (source == null) return 'Pilih sumber simpanan.';
    if (!canWithdrawNow) {
      return source.jenis.withdrawRule ?? 'Belum bisa ditarik bulan ini.';
    }
    final value = amount.value;
    if (value == null || value <= 0) return 'Isi nominal penarikan.';
    final max = (source.saldo - fee).floor();
    if (max <= 0) return 'Saldo belum cukup untuk membayar biaya admin.';
    if (value > max) {
      return 'Maksimal ${AppUtils.formatRupiah(max)}, '
          'karena biaya admin ikut dipotong.';
    }
    return null;
  }

  /// Membuka lembar konfirmasi.
  void review() {
    if (accountNumber == null || !validateAmount()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    pinC.clear();
    pinError.value = null;
    PinConfirmSheet.show(TarikConfirmSheet(controller: this));
  }

  Future<void> submit() async {
    if (!validateAmount() || !validatePin()) return;
    final uuid = selected.value?.jenis.uuid;
    final value = amount.value;
    if (uuid == null || value == null) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final created = await runPinAction(
      () => service.submitTarik(
        PengajuanTarikDto(jenisUuid: uuid, nominal: value, pin: pinC.text),
      ),
      message: 'Mengirim pengajuan...',
      errorTitle: 'Pengajuan gagal',
    );
    if (created == null) return;

    pinC.clear(); // PIN tidak disimpan lebih lama dari yang perlu
    Get.until((route) => route is PageRoute); // tutup lembar konfirmasi
    AppUtils.showSuccess('Pengajuan tarik terkirim');
    // Form diganti detail, supaya prosesnya langsung terlihat.
    Get.offNamed(AppRoutes.pengajuanDetail, arguments: created);
  }

  @override
  void onClose() {
    amountC.dispose();
    super.onClose();
  }
}
