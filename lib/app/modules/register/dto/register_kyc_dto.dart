import '../../../data/network/api_client.dart';

/// Langkah 5 registrasi: rekening bank dan dokumen KYC
/// (`POST /auth/register/kyc`, multipart).
class RegisterKycDto {
  const RegisterKycDto({
    required this.registrationToken,
    required this.bankUuid,
    required this.noRekening,
    required this.fotoKtp,
    required this.fotoSelfie,
  });

  final String registrationToken;
  final String bankUuid;
  final String noRekening;

  /// JPG/PNG sungguhan (server memeriksa isi file).
  final ApiFile fotoKtp;
  final ApiFile fotoSelfie;

  Map<String, String> toFields() => {
    'registration_token': registrationToken,
    'bank_uuid': bankUuid,
    'no_rekening': noRekening,
  };

  List<ApiFile> get files => [fotoKtp, fotoSelfie];
}
