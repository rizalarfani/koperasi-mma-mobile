import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/pembiayaan_service.dart';
import '../controllers/pembiayaan_detail_controller.dart';
import '../models/pembiayaan_record.dart';

class PembiayaanDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<PembiayaanDetailController>(
      () => PembiayaanDetailController(
        service: getIt.get<PembiayaanService>(),
        initial: args is PembiayaanRecord ? args : const PembiayaanRecord(),
      ),
    );
  }
}
