import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../controllers/reset_otp_controller.dart';

class ResetOtpBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ResetOtpController>(
      () => ResetOtpController(service: getIt.get<AuthService>()),
    );
  }
}
