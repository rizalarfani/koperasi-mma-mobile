import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../controllers/forgot_password_controller.dart';

class ForgotPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ForgotPasswordController>(
      () => ForgotPasswordController(service: getIt.get<AuthService>()),
    );
  }
}
