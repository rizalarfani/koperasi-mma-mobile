import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/loan_service.dart';
import '../../../services/pembiayaan_service.dart';
import '../controllers/loan_list_controller.dart';
import '../controllers/pembiayaan_list_controller.dart';

class LoanListBinding extends Bindings {
  @override
  void dependencies() {
    // Argumen `true` membuka segmen Kredit Barang.
    final showPembiayaan = Get.arguments == true;
    Get.lazyPut<LoanListController>(
      () => LoanListController(
        service: getIt.get<LoanService>(),
        showPembiayaan: showPembiayaan,
      ),
    );
    // Baru dibuat (dan memuat) saat segmennya dibuka.
    Get.lazyPut<PembiayaanListController>(
      () => PembiayaanListController(service: getIt.get<PembiayaanService>()),
    );
  }
}
