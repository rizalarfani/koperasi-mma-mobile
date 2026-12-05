import 'dart:convert';

/// Error dari API atau jaringan. Pesan [message] sudah berbahasa Indonesia
/// dan aman ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.code = 'UNKNOWN',
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;

  /// Contoh: `VALIDATION_ERROR`, `UNAUTHORIZED`, `NOT_FOUND`, `BAD_REQUEST`.
  final String code;

  /// Pesan validasi per field (`error.details[]`), mis. `{'nama_lengkap': '...'}`.
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isValidation => code == 'VALIDATION_ERROR';

  factory ApiException.fromBody(int statusCode, String body) {
    Object? json;
    try {
      json = jsonDecode(body);
    } catch (_) {}

    final error = json is Map ? json['error'] : null;
    if (error is Map) {
      final details = <String, String>{};
      final rawDetails = error['details'];
      if (rawDetails is List) {
        for (final d in rawDetails) {
          if (d is Map && d['field'] != null) {
            details['${d['field']}'] = '${d['message'] ?? ''}';
          }
        }
      }
      return ApiException(
        statusCode: statusCode,
        code: '${error['code'] ?? 'UNKNOWN'}',
        message: '${error['message'] ?? _fallback(statusCode)}',
        fieldErrors: details,
      );
    }
    return ApiException(statusCode: statusCode, message: _fallback(statusCode));
  }

  factory ApiException.timeout() => ApiException(
        code: 'TIMEOUT',
        message: 'Koneksi terlalu lama. Silakan coba lagi.',
      );

  factory ApiException.noConnection() => ApiException(
        code: 'NO_CONNECTION',
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );

  static String _fallback(int statusCode) => statusCode >= 500
      ? 'Terjadi kesalahan pada server. Silakan coba lagi nanti.'
      : 'Permintaan gagal ($statusCode).';

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
