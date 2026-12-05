import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/user_service.dart';
import '../controllers/member_card_controller.dart';

class MemberCardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MemberCardController>(
      () => MemberCardController(service: getIt.get<UserService>()),
    );
  }
}
