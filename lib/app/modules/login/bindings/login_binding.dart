import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../../../services/session_service.dart';
import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(
      () => LoginController(
        service: getIt.get<AuthService>(),
        session: getIt.get<SessionService>(),
      ),
    );
  }
}
