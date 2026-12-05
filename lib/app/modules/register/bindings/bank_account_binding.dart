import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/master_service.dart';
import '../../../services/registration_service.dart';
import '../controllers/bank_account_controller.dart';

class BankAccountBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BankAccountController>(
      () => BankAccountController(
        registration: getIt.get<RegistrationService>(),
        master: getIt.get<MasterService>(),
      ),
    );
  }
}
