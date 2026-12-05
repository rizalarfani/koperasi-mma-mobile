import '../data/local/session_storage.dart';
import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../core/errors/api_exception.dart';
import '../core/constants/app_constants.dart';
import '../modules/forgot_password/dto/reset_password_dto.dart';
import '../modules/login/dto/login_dto.dart';
import '../modules/login/models/auth_user.dart';

/// Login, pemulihan sesi, logout, dan lupa password (`/auth/login`,
/// `/auth/me`, `/auth/logout`, `/auth/forgot-password*`, `/auth/reset-password`).
///
/// Satu-satunya service yang menulis ke [SessionStorage].
class AuthService {
  final ApiClient client;
  final SessionStorage session;

  AuthService({required this.client, required this.session});

  /// `POST /auth/login`. Menyimpan sesi bila berhasil.
  ///
  /// `dto.remember` false → sesi hanya berlaku sampai app dibuka lagi.
  Future<AuthUser> login(LoginDto dto) async {
    final res = await client.post(
      ApiConstants.login,
      body: dto.toJson(),
      auth: false,
    );
    final data = res.dataMap;
    final token = data['token'];
    final refreshToken = data['refreshToken'];
    final userJson = data['user'];
    if (token is! String || refreshToken is! String || userJson is! Map) {
      throw ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons server tidak valid. Silakan coba lagi.',
      );
    }

    final user = AuthUser.fromJson(Map<String, dynamic>.from(userJson));
    _ensureRoleAllowed(user);

    await session.save(
      token: token,
      refreshToken: refreshToken,
      user: user.toJson(),
      remember: dto.remember,
    );
    return user;
  }

  /// Memulihkan sesi saat app dibuka. Mengembalikan user bila sesi valid.
  ///
  /// - Tanpa token, atau "Ingat saya" tidak dipilih → `null` (sesi dibuang).
  /// - Token ditolak dan refresh gagal → `null`.
  /// - Server tidak terjangkau → pakai user tersimpan (mode offline).
  Future<AuthUser?> restoreSession() async {
    if (!session.hasSession) return null;
    if (!session.remember) {
      await session.clear();
      return null;
    }

    try {
      final res = await client.get(ApiConstants.me, notifyOnExpired: false);
      final user = AuthUser.fromJson(res.dataMap);
      _ensureRoleAllowed(user);
      await session.saveUser(user.toJson());
      return user;
    } on ApiException catch (e) {
      if (e.code == 'NO_CONNECTION' || e.code == 'TIMEOUT') {
        final cached = session.user;
        return cached == null ? null : AuthUser.fromJson(cached);
      }
      if (e.isUnauthorized || e.code == 'ROLE_NOT_ALLOWED') {
        await session.clear();
        return null;
      }
      rethrow;
    }
  }

  /// `POST /auth/logout`. Sesi lokal **selalu** dihapus, apa pun hasil
  /// request-nya (token sudah kedaluwarsa, tanpa internet, dsb.).
  Future<void> logout() async {
    try {
      await client.post(
        ApiConstants.logout,
        body: {'refreshToken': session.refreshToken},
        notifyOnExpired: false,
      );
    } catch (_) {
      // Diabaikan: logout lokal tetap dijalankan.
    } finally {
      await session.clear();
    }
  }

  /// `POST /auth/forgot-password`: kirim OTP reset ke [email].
  ///
  /// Server selalu menjawab sukses dengan pesan yang sama, baik email
  /// terdaftar maupun tidak (agar status email tidak bocor), dan diam-diam
  /// tidak mengirim ulang bila permintaan terakhir < 60 detik.
  Future<void> requestPasswordReset(String email) async {
    await client.post(
      ApiConstants.forgotPassword,
      body: {'email': email},
      auth: false,
    );
  }

  /// `POST /auth/forgot-password/verify`. Mengembalikan `reset_token`
  /// (64 hex, sekali pakai, berlaku 10 menit). OTP berlaku 5 menit dan
  /// maksimal 5 kali salah.
  Future<String> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    final res = await client.post(
      ApiConstants.forgotPasswordVerify,
      body: {'email': email, 'otp': otp},
      auth: false,
    );
    final token = res.dataMap['reset_token'];
    if (token is! String || token.isEmpty) {
      throw ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons server tidak valid. Silakan coba lagi.',
      );
    }
    return token;
  }

  /// `POST /auth/reset-password`. Token kedaluwarsa/terpakai → 400.
  ///
  /// Server membatalkan refresh token lama begitu password diganti, jadi sesi
  /// lokal (bila diubah saat sedang login) langsung dihapus.
  Future<void> resetPassword(ResetPasswordDto dto) async {
    await client.post(
      ApiConstants.resetPassword,
      body: dto.toJson(),
      auth: false,
    );
    await session.clear();
  }

  void _ensureRoleAllowed(AuthUser user) {
    if (!AppConstants.allowedRoles.contains(user.role)) {
      throw ApiException(
        statusCode: 403,
        code: 'ROLE_NOT_ALLOWED',
        message: 'Akun ini tidak dapat masuk melalui aplikasi anggota.',
      );
    }
  }
}
