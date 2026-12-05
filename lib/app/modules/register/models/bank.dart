import '../../../core/utils/json_utils.dart';

/// Bank dari `GET /master-bank`.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
/// Yang dikirim ke API saat registrasi langkah 5 (KYC) adalah [uuid]
/// (`bank_uuid`); [namaBank] hanya untuk tampilan.
class Bank {
  const Bank({
    this.uuid,
    this.namaBank,
    this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String? uuid;
  final String? namaBank;
  final bool? isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Teks yang ditampilkan di daftar dan pada field setelah bank dipilih.
  String get displayName => namaBank ?? '-';

  /// Bank bisa dipilih bila punya nama dan tidak dinonaktifkan.
  bool get isSelectable => namaBank != null && isActive != false;

  factory Bank.fromJson(Map<String, dynamic> json) => Bank(
    uuid: asString(json['uuid']),
    namaBank: asString(json['nama_bank']),
    isActive: asBool(json['is_active']),
    createdAt: asDateTime(json['created_at']),
    updatedAt: asDateTime(json['updated_at']),
  );
}
