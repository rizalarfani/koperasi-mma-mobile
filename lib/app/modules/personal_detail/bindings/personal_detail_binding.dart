import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/session_service.dart';
import '../controllers/personal_detail_controller.dart';

class PersonalDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PersonalDetailController>(
      () => PersonalDetailController(session: getIt.get<SessionService>()),
    );
  }
}
