import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/setoran_rutin_controller.dart';

class SetoranRutinBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SetoranRutinController>(
      () => SetoranRutinController(service: getIt.get<SimpananService>()),
    );
  }
}
