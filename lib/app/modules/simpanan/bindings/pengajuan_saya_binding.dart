import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/pengajuan_saya_controller.dart';

class PengajuanSayaBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<PengajuanSayaController>(
      () => PengajuanSayaController(
        service: getIt.get<SimpananService>(),
        initial: args is JenisPengajuan ? args : JenisPengajuan.tarik,
      ),
    );
  }
}
