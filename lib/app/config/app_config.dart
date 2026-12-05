import 'package:get/get.dart';

import '../core/constants/global_constants.dart';
import '../core/utils/app_utils.dart';
import '../routes/app_pages.dart';
import '../services/auth_service.dart';
import '../services/loan_service.dart';
import '../services/master_service.dart';
import '../services/pembiayaan_service.dart';
import '../services/registration_service.dart';
import '../services/session_service.dart';
import '../services/simpanan_service.dart';
import '../services/user_service.dart';
import '../data/local/session_storage.dart';
import '../data/network/api_client.dart';

class AppConfig {
  static void injectDependency() {
    getIt.registerSingleton<SessionStorage>(SessionStorage());
    getIt.registerSingleton<ApiClient>(
      ApiClient(
        session: getIt.get<SessionStorage>(),
        // Refresh token gagal / sesi berakhir → kembali ke login.
        onSessionExpired: () {
          getIt.get<SessionService>().clear();
          Get.offAllNamed(AppRoutes.login);
          AppUtils.showWarning(
            'Sesi berakhir',
            'Sesi login telah berakhir, silakan login ulang.',
          );
        },
      ),
    );
    final client = getIt.get<ApiClient>();
    getIt.registerSingleton<AuthService>(
      AuthService(client: client, session: getIt.get<SessionStorage>()),
    );
    getIt.registerSingleton<RegistrationService>(
      RegistrationService(client: client),
    );
    getIt.registerSingleton<UserService>(UserService(client: client));
    getIt.registerSingleton<SimpananService>(SimpananService(client: client));
    getIt.registerSingleton<MasterService>(MasterService(client: client));
    getIt.registerSingleton<LoanService>(LoanService(client: client));
    getIt.registerSingleton<PembiayaanService>(
      PembiayaanService(client: client),
    );
    getIt.registerSingleton<SessionService>(
      SessionService(
        service: getIt.get<UserService>(),
        storage: getIt.get<SessionStorage>(),
      ),
    );
  }
}
