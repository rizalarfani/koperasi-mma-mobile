import 'package:get/get.dart';
import '../../../core/constants/global_constants.dart';
import '../../../services/simpanan_service.dart';
import '../../home/models/saldo_simpanan.dart';
import '../controllers/simpanan_detail_controller.dart';

/// Argumen halaman: `{'row': SaldoRow, 'share': double}`.
class SimpananDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    final map = args is Map ? args : const {};
    final row = map['row'];
    final share = map['share'];
    Get.lazyPut<SimpananDetailController>(
      () => SimpananDetailController(
        service: getIt.get<SimpananService>(),
        row: row is SaldoRow ? row : const SaldoRow('Simpanan', 0),
        share: share is num ? share.toDouble() : 0,
      ),
    );
  }
}
