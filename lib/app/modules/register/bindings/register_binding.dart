import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/registration_service.dart';
import '../controllers/register_controller.dart';

class RegisterBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RegisterController>(
      () => RegisterController(service: getIt.get<RegistrationService>()),
    );
  }
}
