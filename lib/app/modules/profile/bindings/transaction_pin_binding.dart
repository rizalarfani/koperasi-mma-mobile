import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/user_service.dart';
import '../controllers/transaction_pin_controller.dart';

class TransactionPinBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TransactionPinController>(
      () => TransactionPinController(service: getIt.get<UserService>()),
    );
  }
}
