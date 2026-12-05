class ApiConstants {
  ApiConstants._();

  /// Base URL API. Ganti saat build/run:
  /// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api/v1`
  /// (10.0.2.2 = localhost komputer dari Android emulator).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.21.67:5000/api/v1',
  );

  /// Host tanpa path `/api/v1`, dipakai untuk gambar dari API
  /// (`/public/banners/..`, `storage/kyc/..`).
  static String get host {
    final uri = Uri.parse(baseUrl);
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    ).toString();
  }

  /// URL gambar siap muat. [apiHost] hanya diganti di tes.
  ///
  /// URL berkas bertanda tangan dari server dibentuk dari `APP_URL` backend
  /// (bawaan `localhost`), yang tidak terjangkau dari emulator atau ponsel.
  /// Host loopback diganti host API; tanda tangan tidak mencakup host.
  static String assetUrl(String path, {String? apiHost}) {
    final base = apiHost ?? host;
    if (!path.startsWith('http')) {
      return '$base/${path.startsWith('/') ? path.substring(1) : path}';
    }
    final url = Uri.tryParse(path);
    if (url == null || !_loopbackHosts.contains(url.host)) return path;
    final api = Uri.parse(base);
    return Uri(
      scheme: api.scheme,
      host: api.host,
      port: api.hasPort ? api.port : null,
      path: url.path,
      query: url.hasQuery ? url.query : null,
    ).toString();
  }

  static const _loopbackHosts = {'localhost', '127.0.0.1', '::1'};

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String registerPassword = '/auth/register/password';
  static const String registerProfile = '/auth/register/profile';
  static const String registerKyc = '/auth/register/kyc';
  static const String registerComplete = '/auth/register/complete';
  static const String refreshToken = '/auth/refresh-token';
  static const String sendOtp = '/auth/send-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String forgotPassword = '/auth/forgot-password';
  static const String forgotPasswordVerify = '/auth/forgot-password/verify';
  static const String resetPassword = '/auth/reset-password';
  static const String me = '/auth/me';
  static const String logout = '/auth/logout';

  // Users (Anggota)
  static const String profile = '/users/me';
  static const String memberCard = '/users/kartu-anggota';
  static const String transactionPin = '/users/pin';

  // Master & konten
  static const String banks = '/master-bank';
  static const String termsActive = '/terms-conditions/active';
  static const String banners = '/banners';

  // Simpanan
  static const String saldo = '/simpanan/saldo';
  static const String riwayatSimpanan = '/simpanan/riwayat';
  static const String jenisSimpanan = '/jenis-simpanan';
  static const String pengajuanSetoran = '/pengajuan-simpanan';
  static const String setoranSaya = '/pengajuan-simpanan/my-pengajuan';
  static const String pengajuanTarik = '/pengajuan-tarik-simpanan';
  static const String tarikSaya = '/pengajuan-tarik-simpanan/my-tarik';

  // Pinjaman
  static const String produkPinjaman = '/produk-pinjaman';
  static const String simulasiPinjaman = '/pinjaman/simulasi';
  static const String pengajuanPinjaman = '/pinjaman/pengajuan';
  static const String riwayatPinjaman = '/pinjaman/riwayat';

  // Kredit barang
  static const String simulasiPembiayaan = '/pembiayaan/simulasi';
  static const String pengajuanPembiayaan = '/pembiayaan/pengajuan';
  static const String riwayatPembiayaan = '/pembiayaan/riwayat';
}
