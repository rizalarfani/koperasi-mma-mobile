import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/registration_service.dart';
import '../controllers/create_password_controller.dart';

class CreatePasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CreatePasswordController>(
      () => CreatePasswordController(service: getIt.get<RegistrationService>()),
    );
  }
}
