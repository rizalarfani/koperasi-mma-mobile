import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/user_service.dart';
import '../../../services/session_service.dart';
import '../controllers/edit_personal_controller.dart';

class EditPersonalBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<EditPersonalController>(
      () => EditPersonalController(
        service: getIt.get<UserService>(),
        session: getIt.get<SessionService>(),
      ),
    );
  }
}
