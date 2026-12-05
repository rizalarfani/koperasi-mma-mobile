import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/loan_service.dart';
import '../controllers/loan_apply_controller.dart';
import '../models/loan_simulation.dart';

class LoanResultBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<LoanApplyController>(
      () => LoanApplyController(
        service: getIt.get<LoanService>(),
        simulation: args is LoanSimulation ? args : null,
      ),
    );
  }
}
