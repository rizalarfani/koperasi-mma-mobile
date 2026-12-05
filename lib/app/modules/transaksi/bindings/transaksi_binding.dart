import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/loan_service.dart';
import '../../../services/pembiayaan_service.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/transaksi_controller.dart';

class TransaksiBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TransaksiController>(
      () => TransaksiController(
        simpanan: getIt.get<SimpananService>(),
        loan: getIt.get<LoanService>(),
        pembiayaan: getIt.get<PembiayaanService>(),
      ),
    );
  }
}
