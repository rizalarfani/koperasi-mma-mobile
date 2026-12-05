import '../../../core/utils/app_utils.dart';
import '../models/registration_data.dart';

/// Langkah 3–6 butuh `registration_token` dari verifikasi OTP. Bila halaman
/// dibuka tanpa token (mis. aplikasi di-restart di tengah alur, sehingga
/// `Get.arguments` hilang), tampilkan pesan dan batalkan aksi.
bool ensureRegistrationSession(RegistrationData data) {
  if (data.hasToken) return true;
  AppUtils.showWarning(
    'Sesi pendaftaran tidak ditemukan',
    'Silakan ulangi pendaftaran dari awal.',
  );
  return false;
}
