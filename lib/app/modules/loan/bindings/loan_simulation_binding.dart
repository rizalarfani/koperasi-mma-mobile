import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/loan_service.dart';
import '../controllers/loan_simulation_controller.dart';

class LoanSimulationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoanSimulationController>(
      () => LoanSimulationController(service: getIt.get<LoanService>()),
    );
  }
}
