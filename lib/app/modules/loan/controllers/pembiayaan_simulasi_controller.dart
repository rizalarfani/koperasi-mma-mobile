import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../../../services/pembiayaan_service.dart';
import '../dto/simulasi_pembiayaan_dto.dart';
import '../models/pembiayaan_simulasi.dart';

/// Simulasi kredit barang. Angka dihitung server setelah jeda mengetik.
class PembiayaanSimulasiController extends GetxController {
  PembiayaanSimulasiController({
    required this.service,
    this.debounce = const Duration(milliseconds: 400),
  });

  final PembiayaanService service;
  final Duration debounce;

  final priceC = TextEditingController();
  final downC = TextEditingController();
  final tenor = Rxn<int>();
  final priceError = RxnString();
  final downError = RxnString();
  final result = Rxn<SimulasiPembiayaan>();
  final isSimulating = false.obs;
  final simulationError = RxnString();

  /// Berubah tiap input berubah, agar petunjuk di tombol ikut diperbarui.
  final revision = 0.obs;

  Timer? _debounceTimer;

  /// Hanya jawaban untuk permintaan terbaru yang dipakai.
  int _requestId = 0;

  static String tenorLabel(int months) => '$months bulan';

  static final tenorLabels = [
    for (var t = 1; t <= SimulasiPembiayaanDto.maxTenor; t++) tenorLabel(t),
  ];

  void selectTenor(String? label) {
    final index = tenorLabels.indexOf(label ?? '');
    tenor.value = index < 0 ? null : index + 1;
    recalculate();
  }

  void onAmountChanged(String _) => recalculate();

  /// Alasan tombol masih nonaktif; `null` bila hasil sudah ada.
  String? get incompleteHint {
    revision.value; // ikut diamati pembaca
    if (result.value != null) return null;
    if (RupiahInputFormatter.parse(priceC.text) == null) {
      return 'Isi harga barang.';
    }
    if (priceError.value != null || downError.value != null) {
      return 'Periksa harga dan uang muka.';
    }
    if (tenor.value == null) return 'Pilih tenor.';
    return simulationError.value ?? 'Menghitung simulasi…';
  }

  /// Validasi lokal dulu (tanpa request), lalu minta simulasi ke server.
  void recalculate() {
    final price = RupiahInputFormatter.parse(priceC.text);
    final down = RupiahInputFormatter.parse(downC.text) ?? 0;

    _debounceTimer?.cancel();
    _requestId++;
    priceError.value = null;
    downError.value = null;
    simulationError.value = null;
    isSimulating.value = false;
    result.value = null;
    revision.value++;
    if (price == null) return;

    if (price <= 0) {
      priceError.value = 'Harga barang harus lebih dari 0.';
      return;
    }
    if (down >= price) {
      downError.value = 'Uang muka harus lebih kecil dari harga barang.';
      return;
    }
    final months = tenor.value;
    if (months == null) return;

    isSimulating.value = true;
    final id = _requestId;
    final dto = SimulasiPembiayaanDto(
      hargaBarang: price,
      uangMuka: down,
      tenorBulan: months,
    );
    if (debounce == Duration.zero) {
      _simulate(id, dto);
    } else {
      _debounceTimer = Timer(debounce, () => _simulate(id, dto));
    }
  }

  Future<void> retry() async => recalculate();

  Future<void> _simulate(int id, SimulasiPembiayaanDto dto) async {
    try {
      final r = await service.simulate(dto);
      if (id == _requestId) result.value = r;
    } on ApiException catch (e) {
      if (id == _requestId) simulationError.value = e.message;
    } catch (_) {
      if (id == _requestId) {
        simulationError.value = 'Simulasi gagal. Silakan coba lagi.';
      }
    } finally {
      if (id == _requestId) isSimulating.value = false;
    }
  }

  /// Lanjut ke data barang; tidak berbuat apa-apa bila simulasi belum ada.
  void submit() {
    final r = result.value;
    if (r == null) return;
    Get.toNamed(AppRoutes.pembiayaanAjukan, arguments: r);
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    priceC.dispose();
    downC.dispose();
    super.onClose();
  }
}
