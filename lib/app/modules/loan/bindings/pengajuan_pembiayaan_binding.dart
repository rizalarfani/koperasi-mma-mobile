import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/pembiayaan_service.dart';
import '../controllers/pengajuan_pembiayaan_controller.dart';
import '../models/pembiayaan_simulasi.dart';

class PengajuanPembiayaanBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<PengajuanPembiayaanController>(
      () => PengajuanPembiayaanController(
        service: getIt.get<PembiayaanService>(),
        simulation: args is SimulasiPembiayaan ? args : null,
      ),
    );
  }
}
