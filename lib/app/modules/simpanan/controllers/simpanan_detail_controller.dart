import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/simpanan_service.dart';
import '../../home/models/saldo_simpanan.dart';
import '../../transaksi/models/transaksi_item.dart';

/// Detail satu jenis simpanan: saldo, aturan, dan mutasi terbaru jenis itu.
class SimpananDetailController extends GetxController {
  SimpananDetailController({
    required this.service,
    required this.row,
    required this.share,
  });

  final SimpananService service;
  final SaldoRow row;

  /// Porsi terhadap total saldo, 0..1.
  final double share;

  static const mutasiLimit = 10;

  final mutasi = <TransaksiItem>[].obs;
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
      final result = await service.getRiwayatSimpanan(
        limit: mutasiLimit,
        jenisSimpanan: row.kategori,
      );
      mutasi.assignAll(
        result.items
            .where((t) => t.isSetor || t.isTarik)
            .map(TransaksiItem.fromSimpanan),
      );
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Pokok dan Wajib tidak dapat ditarik selama anggota aktif (aturan server).
  bool get canWithdraw =>
      !{'pokok', 'wajib'}.contains(row.kategori.toLowerCase());
}
