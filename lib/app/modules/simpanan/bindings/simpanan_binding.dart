import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/simpanan_controller.dart';

class SimpananBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SimpananController>(
      () => SimpananController(service: getIt.get<SimpananService>()),
    );
  }
}
