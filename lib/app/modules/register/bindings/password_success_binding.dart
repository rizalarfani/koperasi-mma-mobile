import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../controllers/password_success_controller.dart';

class PasswordSuccessBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PasswordSuccessController>(
      () => PasswordSuccessController(service: getIt.get<AuthService>()),
    );
  }
}
