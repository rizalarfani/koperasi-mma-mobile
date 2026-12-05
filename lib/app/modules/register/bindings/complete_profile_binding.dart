import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/registration_service.dart';
import '../controllers/complete_profile_controller.dart';

class CompleteProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CompleteProfileController>(
      () =>
          CompleteProfileController(service: getIt.get<RegistrationService>()),
    );
  }
}
