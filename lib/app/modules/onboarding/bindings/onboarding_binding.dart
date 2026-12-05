import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OnboardingController>(
      () => OnboardingController(service: getIt.get<AuthService>()),
    );
  }
}
