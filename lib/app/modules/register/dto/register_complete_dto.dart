import '../../../data/network/api_client.dart';

/// Langkah 6 registrasi: persetujuan syarat & ketentuan dan tanda tangan
/// (`POST /auth/register/complete`, multipart).
class RegisterCompleteDto {
  const RegisterCompleteDto({
    required this.registrationToken,
    required this.termsUuid,
    required this.tandaTangan,
  });

  final String registrationToken;

  /// `uuid` syarat & ketentuan aktif yang disetujui.
  final String termsUuid;

  /// Wajib PNG.
  final ApiFile tandaTangan;

  /// `agree_terms` selalu `true`: dokumen ini hanya dibuat setelah pengguna
  /// mencentang persetujuan.
  Map<String, String> toFields() => {
    'registration_token': registrationToken,
    'agree_terms': 'true',
    'terms_uuid': termsUuid,
  };

  List<ApiFile> get files => [tandaTangan];
}
