import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/pembiayaan_service.dart';
import '../models/pembiayaan_record.dart';

/// Detail satu kredit barang. Data dari daftar tampil dulu; jadwal angsuran
/// menyusul dari `GET /pembiayaan/riwayat/{uuid}`.
class PembiayaanDetailController extends GetxController {
  PembiayaanDetailController({
    required this.service,
    required PembiayaanRecord initial,
  }) : record = Rx<PembiayaanRecord>(initial);

  final PembiayaanService service;
  final Rx<PembiayaanRecord> record;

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
