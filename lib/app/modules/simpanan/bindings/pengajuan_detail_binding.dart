import 'package:get/get.dart';

import '../../../core/constants/global_constants.dart';
import '../../../services/simpanan_service.dart';
import '../controllers/pengajuan_detail_controller.dart';
import '../models/pengajuan.dart';

class PengajuanDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    Get.lazyPut<PengajuanDetailController>(
      () => PengajuanDetailController(
        service: getIt.get<SimpananService>(),
        initial: args is Pengajuan ? args : const PengajuanTarik(),
      ),
    );
  }
}
