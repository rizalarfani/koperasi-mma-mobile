import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../data/network/api_client.dart';

/// Body `POST /pinjaman/pengajuan` (multipart).
class PengajuanPinjamanDto {
  const PengajuanPinjamanDto({
    required this.produkUuid,
    required this.nominal,
    required this.tenorBulan,
    required this.pin,
    this.tujuan,
    this.dokumen = const [],
  });

  final String produkUuid;
  final int nominal;
  final int tenorBulan;

  /// PIN transaksi 6 digit (wajib di server). Jangan di-log atau disimpan.
  final String pin;

  /// Opsional, maksimal 1000 karakter.
  final String? tujuan;

  /// Foto pendukung (JPG/PNG), maksimal 5; masing-masing dikirim sebagai field `dokumen`.
  final List<ApiFile> dokumen;

  /// Batas dari server.
  static const maxDokumen = PhotoAttachmentMixin.maxPhotos;
  static const maxTujuanLength = 1000;

  Map<String, String> toFields() {
    final purpose = tujuan?.trim();
    return {
      'produk_pinjaman_uuid': produkUuid,
      'nominal_pinjaman': '$nominal',
      'tenor_bulan': '$tenorBulan',
      'pin': pin,
      if (purpose != null && purpose.isNotEmpty) 'tujuan_pinjaman': purpose,
    };
  }

  List<ApiFile> get files => dokumen;
}
