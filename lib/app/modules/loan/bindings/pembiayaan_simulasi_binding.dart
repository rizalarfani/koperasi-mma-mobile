import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/pembiayaan_service.dart';
import '../controllers/pembiayaan_simulasi_controller.dart';

class PembiayaanSimulasiBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PembiayaanSimulasiController>(
      () =>
          PembiayaanSimulasiController(service: getIt.get<PembiayaanService>()),
    );
  }
}
