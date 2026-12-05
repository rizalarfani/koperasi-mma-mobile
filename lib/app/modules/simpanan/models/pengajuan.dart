import '../../../core/utils/json_utils.dart';
import 'jenis_simpanan.dart';

/// Pengajuan simpanan milik anggota: penarikan atau setoran rutin.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
sealed class Pengajuan {
  const Pengajuan({
    this.uuid,
    this.status,
    this.keterangan,
    this.createdAt,
    this.updatedAt,
    this.jenis,
  });

  final String? uuid;
  final String? status;
  final String? keterangan;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final JenisSimpanan? jenis;

  /// Angka utama pengajuan.
  double? get nominal;

  bool get isWaiting => status == 'Menunggu';

  String get jenisLabel => jenis?.label ?? 'Simpanan';

  static JenisSimpanan? _jenis(Object? json) {
    final map = asMap(json);
    return map == null ? null : JenisSimpanan.fromJson(map);
  }
}

/// `/pengajuan-tarik-simpanan`: Menunggu → Disetujui → Selesai, atau Ditolak.
class PengajuanTarik extends Pengajuan {
  const PengajuanTarik({
    super.uuid,
    super.status,
    super.keterangan,
    super.createdAt,
    super.updatedAt,
    super.jenis,
    this.nominalTarik,
    this.biayaAdmin,
    this.namaBank,
    this.noRekening,
  });

  final double? nominalTarik;
  final double? biayaAdmin;

  /// Rekening tujuan pencairan (`user.nama_bank`, `user.no_rekening`).
  final String? namaBank;
  final String? noRekening;

  @override
  double? get nominal => nominalTarik;

  /// Yang dipotong dari saldo saat pencairan: nominal + biaya admin.
  double? get totalDipotong => (nominalTarik == null || biayaAdmin == null)
      ? null
      : nominalTarik! + biayaAdmin!;

  factory PengajuanTarik.fromJson(Map<String, dynamic> json) {
    final user = asMap(json['user']);
    return PengajuanTarik(
      uuid: asString(json['uuid']),
      status: asString(json['status']),
      keterangan: asString(json['keterangan']),
      createdAt: asDateTime(json['created_at']),
      updatedAt: asDateTime(json['updated_at']),
      jenis: Pengajuan._jenis(json['jenis_simpanan']),
      nominalTarik: asDouble(json['nominal_tarik']),
      biayaAdmin: asDouble(json['biaya_admin']),
      namaBank: asString(user?['nama_bank']),
      noRekening: asString(user?['no_rekening']),
    );
  }
}

/// `/pengajuan-simpanan`: Menunggu → Disetujui (aktif/nonaktif), atau Ditolak.
class PengajuanSetoran extends Pengajuan {
  const PengajuanSetoran({
    super.uuid,
    super.status,
    super.keterangan,
    super.createdAt,
    super.updatedAt,
    super.jenis,
    this.nominalPerBulan,
    this.isActive,
    this.jumlahDokumen = 0,
  });

  final double? nominalPerBulan;
  final bool? isActive;
  final int jumlahDokumen;

  @override
  double? get nominal => nominalPerBulan;

  /// Disetujui lalu dihentikan.
  bool get isStopped => status == 'Disetujui' && isActive == false;

  /// Status tampil: setoran yang sudah dihentikan tidak lagi "Disetujui".
  String? get statusLabel => isStopped ? 'Dihentikan' : status;

  factory PengajuanSetoran.fromJson(Map<String, dynamic> json) {
    final docs = json['dokumen'];
    return PengajuanSetoran(
      uuid: asString(json['uuid']),
      status: asString(json['status']),
      keterangan: asString(json['keterangan']),
      createdAt: asDateTime(json['created_at']),
      updatedAt: asDateTime(json['updated_at']),
      jenis: Pengajuan._jenis(json['jenis_simpanan']),
      nominalPerBulan: asDouble(json['nominal_per_bulan']),
      isActive: asBool(json['is_active']),
      jumlahDokumen: docs is List ? docs.length : 0,
    );
  }
}
