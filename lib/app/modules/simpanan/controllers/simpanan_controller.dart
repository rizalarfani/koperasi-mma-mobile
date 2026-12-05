import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/simpanan_service.dart';
import '../../home/models/saldo_simpanan.dart';

/// Tab Simpan: total dan rincian saldo per jenis simpanan.
class SimpananController extends GetxController {
  SimpananController({required this.service});

  final SimpananService service;

  final saldo = Rxn<SaldoSummary>();

  /// true sejak awal agar shimmer langsung tampil.
  final isLoading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      saldo.value = await service.getSaldo();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Porsi [row] terhadap total saldo, 0..1 (0 bila total nol).
  double share(SaldoRow row) {
    final total = saldo.value?.rows.fold<double>(0, (s, r) => s + r.saldo) ?? 0;
    return total <= 0 ? 0 : (row.saldo / total).clamp(0, 1);
  }
}
