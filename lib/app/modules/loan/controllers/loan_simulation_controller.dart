import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/loan_service.dart';
import '../dto/simulasi_pinjaman_dto.dart';
import '../models/loan_product.dart';
import '../models/loan_simulation.dart';
import '../../../core/utils/rupiah_input_formatter.dart';

class LoanSimulationController extends GetxController {
  LoanSimulationController({
    required this.service,
    this.debounce = const Duration(milliseconds: 400),
  });

  final LoanService service;

  /// Jeda sejak input terakhir sebelum simulasi diminta ke server.
  final Duration debounce;

  /// Produk dari `GET /produk-pinjaman`.
  final products = <LoanProduct>[].obs;

  /// true sejak awal agar shimmer langsung tampil.
  final isLoadingProducts = true.obs;
  final productsError = RxnString();

  final amountC = TextEditingController();
  final selectedProduct = Rxn<LoanProduct>();
  final tenor = Rxn<int>();
  final amountError = RxnString();
  final result = Rxn<LoanSimulation>();

  /// Simulasi sedang dihitung server.
  final isSimulating = false.obs;
  final simulationError = RxnString();

  Timer? _debounceTimer;

  /// Hanya jawaban untuk permintaan terbaru yang dipakai.
  int _requestId = 0;

  @override
  void onInit() {
    super.onInit();
    loadProducts();
  }

  Future<void> loadProducts() async {
    isLoadingProducts.value = true;
    productsError.value = null;
    try {
      products.assignAll(await service.getProducts());
    } on ApiException catch (e) {
      productsError.value = e.message;
    } catch (_) {
      productsError.value = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
    } finally {
      isLoadingProducts.value = false;
    }
  }

  List<String> get tenorLabels => [
    for (final t in selectedProduct.value?.tenors ?? const <int>[])
      tenorLabel(t),
  ];

  static String tenorLabel(int months) => '$months Bulan';

  String? get selectedTenorLabel =>
      tenor.value == null ? null : tenorLabel(tenor.value!);

  /// Memilih produk: tenor yang tidak berlaku direset, lalu simulasi dihitung
  /// ulang otomatis.
  void selectProduct(LoanProduct? product) {
    selectedProduct.value = product;
    if (product != null && !product.tenors.contains(tenor.value)) {
      tenor.value = null;
    }
    recalculate();
  }

  void selectTenor(String? label) {
    final product = selectedProduct.value;
    tenor.value = product?.tenors.firstWhereOrNull(
      (t) => tenorLabel(t) == label,
    );
    recalculate();
  }

  void onAmountChanged(String _) => recalculate();

  /// Langkah berikutnya yang belum lengkap, ditampilkan di dekat tombol agar
  /// jelas kenapa tombol nonaktif. `null` bila hasil simulasi sudah ada.
  /// Tidak reaktif terhadap teks nominal; pembaca perlu mendengarkan [amountC].
  String? get incompleteHint {
    if (result.value != null) return null;
    if (selectedProduct.value == null) {
      return 'Pilih produk pinjaman terlebih dahulu.';
    }
    if (amountError.value != null) {
      return 'Sesuaikan jumlah pinjaman dengan plafon.';
    }
    if (RupiahInputFormatter.parse(amountC.text) == null) {
      return 'Isi jumlah pinjaman.';
    }
    if (tenor.value == null) return 'Pilih tenor pinjaman.';
    return simulationError.value ?? 'Menghitung simulasi…';
  }

  /// Dipanggil tiap produk, nominal, atau tenor berubah: validasi lokal
  /// dulu (tanpa request), lalu minta simulasi ke server setelah [debounce].
  void recalculate() {
    final product = selectedProduct.value;
    final amount = RupiahInputFormatter.parse(amountC.text);

    _debounceTimer?.cancel();
    _requestId++; // jawaban untuk input lama diabaikan
    amountError.value = null;
    simulationError.value = null;
    isSimulating.value = false;
    result.value = null;
    if (product == null || amount == null) return;

    amountError.value = product.validateAmount(amount, AppUtils.formatRupiah);
    final months = tenor.value;
    if (amountError.value != null || months == null || product.uuid == null) {
      return;
    }

    isSimulating.value = true;
    final id = _requestId;
    if (debounce == Duration.zero) {
      _simulate(id, product, amount, months); // tanpa jeda (mis. di tes)
    } else {
      _debounceTimer = Timer(
        debounce,
        () => _simulate(id, product, amount, months),
      );
    }
  }

  Future<void> _simulate(
    int id,
    LoanProduct product,
    int amount,
    int months,
  ) async {
    try {
      final r = await service.simulate(
        product,
        SimulasiPinjamanDto(
          produkUuid: product.uuid!,
          nominal: amount,
          tenorBulan: months,
        ),
      );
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

  /// Buka halaman hasil; tidak berbuat apa-apa bila simulasi belum ada.
  void submit() {
    final r = result.value;
    if (r == null) return;
    Get.toNamed(AppRoutes.loanResult, arguments: r);
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    amountC.dispose();
    super.onClose();
  }
}
