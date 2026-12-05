import 'package:get/get.dart';

import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/session_service.dart';

/// Menu Keamanan: PIN transaksi dan ubah password.
class SecurityController extends GetxController {
  SecurityController({required this.session});

  final SessionService session;

  void openTransactionPin() => Get.toNamed(AppRoutes.transactionPin);

  /// API belum punya "ubah password" untuk anggota yang sedang login, jadi
  /// dipakai alur lupa password dengan email terisi.
  void changePassword() {
    final email = session.profile.value?.email ?? session.savedLogin?.email;
    if (email == null || email.isEmpty) {
      AppUtils.showWarning(
        'Email belum termuat',
        'Buka ulang halaman Profil lalu coba lagi.',
      );
      return;
    }
    Get.toNamed(AppRoutes.forgotPassword, arguments: email);
  }
}
