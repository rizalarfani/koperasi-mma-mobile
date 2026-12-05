import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/loan_service.dart';
import '../controllers/loan_detail_controller.dart';
import '../models/loan_record.dart';

/// Argumen halaman: [LoanRecord] (dari daftar atau detail angsuran).
class LoanDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<LoanDetailController>(
      () => LoanDetailController(
        service: getIt.get<LoanService>(),
        initial: args is LoanRecord ? args : const LoanRecord(),
      ),
    );
  }
}
