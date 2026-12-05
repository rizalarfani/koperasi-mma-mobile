import '../../../core/utils/json_utils.dart';

/// Banner promosi dari `GET /banners`.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
/// Dinamai `HomeBanner` agar tidak bentrok dengan widget `Banner` milik Flutter.
class HomeBanner {
  const HomeBanner({
    this.uuid,
    this.title,
    this.imageUrl,
    this.position,
    this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String? uuid;
  final String? title;

  /// URL penuh (`https://...`) atau path relatif (`/public/banners/...`);
  /// ubah dengan `ApiConstants.assetUrl` sebelum ditampilkan.
  final String? imageUrl;

  /// Urutan tampil (kecil lebih dulu).
  final int? position;
  final bool? isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Banner layak tampil bila punya gambar dan tidak dinonaktifkan.
  bool get isDisplayable => imageUrl != null && isActive != false;

  factory HomeBanner.fromJson(Map<String, dynamic> json) => HomeBanner(
    uuid: asString(json['uuid']),
    title: asString(json['title']),
    imageUrl: asString(json['image_url']),
    position: asInt(json['position']),
    isActive: asBool(json['is_active']),
    createdAt: asDateTime(json['created_at']),
    updatedAt: asDateTime(json['updated_at']),
  );
}
