import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';

class OnboardingController extends GetxController {
  final AuthService service;

  OnboardingController({required this.service});

  /// true selama sesi tersimpan sedang diperiksa (tombol "Masuk" disembunyikan).
  final isChecking = true.obs;

  @override
  void onInit() {
    super.onInit();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await service.restoreSession();
      if (user != null) {
        Get.offAllNamed(AppRoutes.home);
        return;
      }
    } catch (_) {
      // Error tak terduga saat cek sesi → tampilkan onboarding seperti biasa.
    }
    isChecking.value = false;
  }

  void goToLogin() {
    Get.toNamed(AppRoutes.login);
  }
}
