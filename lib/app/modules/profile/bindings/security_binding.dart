import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/session_service.dart';
import '../controllers/security_controller.dart';

class SecurityBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SecurityController>(
      () => SecurityController(session: getIt.get<SessionService>()),
    );
  }
}
