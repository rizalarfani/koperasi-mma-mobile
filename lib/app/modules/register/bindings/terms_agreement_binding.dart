import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/master_service.dart';
import '../../../services/registration_service.dart';
import '../controllers/terms_agreement_controller.dart';

class TermsAgreementBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TermsAgreementController>(
      () => TermsAgreementController(
        registration: getIt.get<RegistrationService>(),
        master: getIt.get<MasterService>(),
      ),
    );
  }
}
