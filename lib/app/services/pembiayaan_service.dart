import '../core/errors/api_exception.dart';
import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../data/network/api_response.dart';
import '../modules/loan/dto/pengajuan_pembiayaan_dto.dart';
import '../modules/loan/dto/simulasi_pembiayaan_dto.dart';
import '../modules/loan/models/pembiayaan_record.dart';
import '../modules/loan/models/pembiayaan_simulasi.dart';

/// Kredit barang (`/pembiayaan/*`).
class PembiayaanService {
  final ApiClient client;

  PembiayaanService({required this.client});

  /// `POST /pembiayaan/simulasi` — perhitungan resmi dari server.
  Future<SimulasiPembiayaan> simulate(SimulasiPembiayaanDto dto) async {
    final res = await client.post(
      ApiConstants.simulasiPembiayaan,
      body: dto.toJson(),
    );
    final result = SimulasiPembiayaan.tryParse(dto, res.dataMap);
    if (result == null) {
      throw ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons simulasi tidak valid. Silakan coba lagi.',
      );
    }
    return result;
  }

  /// `POST /pembiayaan/pengajuan` (multipart). Butuh PIN transaksi.
  ///
  /// Galat penting: 401 (PIN salah), 403 (status bukan Aktif), 400 (PIN belum
  /// diatur / masih ada pengajuan menunggu).
  Future<PembiayaanRecord> submit(PengajuanPembiayaanDto dto) async {
    final res = await client.postMultipart(
      ApiConstants.pengajuanPembiayaan,
      fields: dto.toFields(),
      files: dto.files,
    );
    return PembiayaanRecord.fromJson(res.dataMap);
  }

  /// `GET /pembiayaan/riwayat`, terbaru lebih dulu. Tanpa jadwal angsuran.
  Future<({List<PembiayaanRecord> items, PageMeta? meta})> getRiwayat({
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    final res = await client.get(
      ApiConstants.riwayatPembiayaan,
      query: {
        'page': page,
        'limit': limit,
        'status_pengajuan': ?status,
        'sortBy': 'created_at',
        'sortOrder': 'DESC',
      },
    );
    return (
      items: res.dataList.map(PembiayaanRecord.fromJson).toList(),
      meta: res.page,
    );
  }

  /// `GET /pembiayaan/riwayat/{uuid}` — detail beserta jadwal angsuran.
  Future<PembiayaanRecord> getRiwayatDetail(String uuid) async {
    final res = await client.get('${ApiConstants.riwayatPembiayaan}/$uuid');
    return PembiayaanRecord.fromJson(res.dataMap);
  }
}
