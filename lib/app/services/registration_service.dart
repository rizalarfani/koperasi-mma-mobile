import '../core/errors/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../modules/register/dto/register_complete_dto.dart';
import '../modules/register/dto/register_dto.dart';
import '../modules/register/dto/register_kyc_dto.dart';
import '../modules/register/dto/register_password_dto.dart';
import '../modules/register/dto/register_profile_dto.dart';
import '../modules/register/models/registered_user.dart';

/// Registrasi anggota 6 langkah (`/auth/register*`, `/auth/verify-otp`, `/auth/send-otp`).
///
/// Alur 6 langkah, semuanya publik (tanpa token login). Langkah 2 menghasilkan
/// `registration_token` yang wajib dikirim di langkah 3–6. Server menolak
/// langkah yang tidak berurutan (403) dan token kedaluwarsa (24 jam).
/// Payload langkah dengan lebih dari dua parameter dibungkus DTO
/// (`modules/register/dto/`).
class RegistrationService {
  final ApiClient client;

  RegistrationService({required this.client});

  /// Langkah 1 — `POST /auth/register`: kirim data awal; OTP dikirim ke email.
  /// Galat: NIPY/email sudah terdaftar (400), validasi (`fieldErrors`).
  Future<void> startRegistration(RegisterDto dto) async {
    await client.post(ApiConstants.register, body: dto.toJson(), auth: false);
  }

  /// Kirim ulang OTP registrasi — `POST /auth/send-otp`. Server membatasi
  /// 3 kali kirim ulang dan jeda 60 detik (429 dengan pesan siap tampil).
  Future<void> resendRegistrationOtp(String email) async {
    await client.post(
      ApiConstants.sendOtp,
      body: {'email': email},
      auth: false,
    );
  }

  /// Langkah 2 — `POST /auth/verify-otp`. Mengembalikan `registration_token`.
  /// Server membatasi 5 kali salah OTP.
  Future<String> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async {
    final res = await client.post(
      ApiConstants.verifyOtp,
      body: {'email': email, 'otp': otp},
      auth: false,
    );
    final token = res.dataMap['registration_token'];
    if (token is! String || token.isEmpty) {
      throw ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons server tidak valid. Silakan coba lagi.',
      );
    }
    return token;
  }

  /// Langkah 3 — `POST /auth/register/password`. PIN (6 digit angka) opsional
  /// di server; dikirim hanya bila diisi.
  Future<void> setRegistrationPassword(RegisterPasswordDto dto) async {
    await client.post(
      ApiConstants.registerPassword,
      body: dto.toJson(),
      auth: false,
    );
  }

  /// Langkah 4 — `POST /auth/register/profile`. `jenisKelamin` harus
  /// `Laki-laki` atau `Perempuan`; `nik` 16 digit (unik).
  Future<void> setRegistrationProfile(RegisterProfileDto dto) async {
    await client.post(
      ApiConstants.registerProfile,
      body: dto.toJson(),
      auth: false,
    );
  }

  /// Langkah 5 — `POST /auth/register/kyc` (multipart). Foto KTP dan selfie
  /// harus JPG/PNG sungguhan (server memeriksa isi file).
  Future<void> setRegistrationKyc(RegisterKycDto dto) async {
    await client.postMultipart(
      ApiConstants.registerKyc,
      fields: dto.toFields(),
      files: dto.files,
      auth: false,
    );
  }

  /// Langkah 6 — `POST /auth/register/complete` (multipart). Membuat akun
  /// berstatus "Menunggu Verifikasi". Tanda tangan wajib PNG.
  Future<RegisteredUser> completeRegistration(RegisterCompleteDto dto) async {
    final res = await client.postMultipart(
      ApiConstants.registerComplete,
      fields: dto.toFields(),
      files: dto.files,
      auth: false,
    );
    return RegisteredUser.fromJson(asMap(res.dataMap['user']) ?? const {});
  }
}
