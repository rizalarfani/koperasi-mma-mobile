import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/registration_service.dart';
import '../controllers/otp_controller.dart';

class OtpBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OtpController>(
      () => OtpController(service: getIt.get<RegistrationService>()),
    );
  }
}
