import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/loan_service.dart';
import '../models/loan_record.dart';

/// Detail satu pinjaman. Data dari daftar tampil lebih dulu; jadwal angsuran
/// dan rincian lengkap menyusul dari `GET /pinjaman/riwayat/{uuid}`.
class LoanDetailController extends GetxController {
  LoanDetailController({required this.service, required LoanRecord initial})
    : record = Rx<LoanRecord>(initial);

  final LoanService service;
  final Rx<LoanRecord> record;

  /// Memuat rincian lengkap (angsuran belum tiba).
  final isLoading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final uuid = record.value.uuid;
    if (uuid == null) {
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    error.value = null;
    try {
      record.value = await service.getRiwayatDetail(uuid);
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }
}
