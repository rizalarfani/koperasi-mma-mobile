import 'package:get/get.dart';

import '../controllers/pin_entry_controller.dart';
import '../models/pin_request.dart';

class PinEntryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PinEntryController>(
      () => PinEntryController(request: Get.arguments as PinRequest<dynamic>),
    );
  }
}
