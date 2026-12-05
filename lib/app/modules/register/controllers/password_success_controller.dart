import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';

class PasswordSuccessController extends GetxController {
  final AuthService service;

  PasswordSuccessController({required this.service});

  void backToLogin() => Get.offAllNamed(AppRoutes.login);
}
