import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/auth_service.dart';
import '../../../services/user_service.dart';
import '../../../services/session_service.dart';
import '../controllers/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileController>(
      () => ProfileController(
        auth: getIt.get<AuthService>(),
        user: getIt.get<UserService>(),
        session: getIt.get<SessionService>(),
      ),
    );
  }
}
