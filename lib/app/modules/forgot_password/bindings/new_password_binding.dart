import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../controllers/new_password_controller.dart';

class NewPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NewPasswordController>(
      () => NewPasswordController(service: getIt.get<AuthService>()),
    );
  }
}
