import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/confirm_sheet.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../../../services/session_service.dart';
import '../../../services/simpanan_service.dart';
import '../../home/models/saldo_simpanan.dart';
import '../../pin_entry/controllers/pin_entry_controller.dart';
import '../../pin_entry/models/pin_request.dart';
import '../dto/pengajuan_tarik_dto.dart';
import '../models/jenis_simpanan.dart';
import '../models/pengajuan.dart';
import '../utils/sumber_tarik.dart';
import '../views/tarik_dana_view.dart' show TarikConfirmSheet;

/// Form penarikan simpanan: pilih sumber, isi nominal, konfirmasi dengan PIN.
class TarikDanaController extends GetxController {
  TarikDanaController({
    required this.service,
    required this.session,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final SimpananService service;
  final SessionService session;
  final DateTime Function() _now;

  static const fee = AppConstants.biayaAdminTarik;

  /// Nominal cepat; hanya yang masih di bawah batas yang ditampilkan.
  static const presets = [100000, 250000, 500000];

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

  /// Aturan bulan penarikan simpanan terpilih; `null` bila belum ada pilihan.
  AturanTarik? get aturan => selected.value?.aturan(_now().month);

  /// Nominal diterima terbesar: saldo dikurangi biaya admin (ikut dipotong).
  /// `0` bila belum ada pilihan atau saldo tak cukup untuk biaya admin.
  int get maxAmount {
    final source = selected.value;
    if (source == null) return 0;
    final max = (source.saldo - fee).floor();
    return max > 0 ? max : 0;
  }

  /// Badge nominal cepat yang masih muat di bawah [maxAmount]. Nominal yang
  /// sama dengan batas diwakili badge "Semua".
  List<int> get quickAmounts => [
    for (final p in presets)
      if (p < maxAmount) p,
  ];

  /// Perkiraan potongan saldo; `null` sebelum nominal diisi.
  int? get totalDipotong {
    final value = amount.value;
    return value == null ? null : value + fee;
  }

  /// Perkiraan saldo setelah penarikan; `null` sebelum nominal diisi atau
  /// bila nominal melebihi saldo.
  double? get sisaSaldo {
    final source = selected.value;
    final total = totalDipotong;
    if (source == null || total == null) return null;
    final sisa = source.saldo - total;
    return sisa < 0 ? null : sisa;
  }

  void select(SumberTarik source) {
    if (selected.value == source) return;
    selected.value = source;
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
    final max = maxAmount;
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
    ConfirmSheet.show(TarikConfirmSheet(controller: this));
  }

  /// "Lanjutkan" di lembar konfirmasi: layar PIN mengirim pengajuan.
  /// Sukses → lembar ditutup, toast, form diganti detail pengajuan.
  Future<void> confirm() async {
    if (!validateAmount()) return;
    final created = await PinEntryController.open(
      PinRequest<PengajuanTarik>(
        description: 'Tarik dana ${AppUtils.formatRupiah(amount.value)}',
        loadingMessage: 'Mengirim pengajuan...',
        errorTitle: 'Pengajuan gagal',
        submit: submitWithPin,
      ),
    );
    if (created == null) return; // dibatalkan atau gagal

    Get.until((route) => route is PageRoute); // tutup lembar konfirmasi
    AppUtils.showSuccess('Pengajuan tarik terkirim');
    // Form diganti detail, supaya prosesnya langsung terlihat.
    Get.offNamed(AppRoutes.pengajuanDetail, arguments: created);
  }

  /// Dipanggil layar PIN. Hanya setelah [confirm] memvalidasi isian.
  Future<PengajuanTarik> submitWithPin(String pin) => service.submitTarik(
    PengajuanTarikDto(
      jenisUuid: selected.value!.jenis.uuid!,
      nominal: amount.value!,
      pin: pin,
    ),
  );

  @override
  void onClose() {
    amountC.dispose();
    super.onClose();
  }
}
