import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/master_service.dart';
import '../../../services/simpanan_service.dart';
import '../../../services/session_service.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () => HomeController(
        simpanan: getIt.get<SimpananService>(),
        master: getIt.get<MasterService>(),
        session: getIt.get<SessionService>(),
      ),
    );
  }
}
