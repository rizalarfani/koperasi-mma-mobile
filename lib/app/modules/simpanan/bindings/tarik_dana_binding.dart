import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/session_service.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/tarik_dana_controller.dart';

class TarikDanaBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TarikDanaController>(
      () => TarikDanaController(
        service: getIt.get<SimpananService>(),
        session: getIt.get<SessionService>(),
      ),
    );
  }
}
