import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../core/errors/api_exception.dart';
import '../data/network/api_response.dart';
import '../modules/home/models/saldo_simpanan.dart';
import '../modules/home/models/transaksi_simpanan.dart';
import '../modules/simpanan/dto/pengajuan_setoran_dto.dart';
import '../modules/simpanan/dto/pengajuan_tarik_dto.dart';
import '../modules/simpanan/models/jenis_simpanan.dart';
import '../modules/simpanan/models/pengajuan.dart';

/// Satu halaman daftar pengajuan.
typedef PengajuanPage<T> = ({List<T> items, PageMeta? meta});

/// Saldo, riwayat transaksi, dan pengajuan simpanan.
class SimpananService {
  final ApiClient client;

  SimpananService({required this.client});

  /// `GET /simpanan/saldo` — ringkasan saldo per kategori + `meta.total_saldo`.
  Future<SaldoSummary> getSaldo() async {
    final res = await client.get(ApiConstants.saldo);
    return SaldoSummary.fromJson(res.dataList, res.meta);
  }

  /// `GET /simpanan/riwayat` — riwayat transaksi simpanan anggota.
  ///
  /// Meminta urutan terbaru lebih dulu (`sortBy=created_at&sortOrder=desc`).
  /// Bila server menolak parameter urutan (400 validasi), diulang tanpa
  /// parameter itu; pemanggil tetap harus mengurutkan sendiri.
  Future<({List<TransaksiSimpanan> items, PageMeta? meta})> getRiwayatSimpanan({
    int page = 1,
    int limit = 5,
    String? jenisSimpanan,
    String? jenisTransaksi,
  }) async {
    Future<ApiResponse> fetch({required bool sorted}) => client.get(
      ApiConstants.riwayatSimpanan,
      query: {
        'page': page,
        'limit': limit,
        'jenis_simpanan': ?jenisSimpanan,
        'jenis_transaksi': ?jenisTransaksi,
        if (sorted) 'sortBy': 'created_at',
        if (sorted) 'sortOrder': 'desc',
      },
    );

    ApiResponse res;
    try {
      res = await fetch(sorted: true);
    } on ApiException catch (e) {
      if (!e.isValidation) rethrow;
      res = await fetch(sorted: false);
    }
    return (
      items: res.dataList.map(TransaksiSimpanan.fromJson).toList(),
      meta: res.page,
    );
  }

  /// `GET /jenis-simpanan` — semua halaman.
  Future<List<JenisSimpanan>> getJenisSimpanan() async {
    const maxPages = 10; // pengaman agar tidak berputar tanpa akhir
    final result = <JenisSimpanan>[];
    var page = 1;
    while (true) {
      final res = await client.get(
        ApiConstants.jenisSimpanan,
        query: {'page': page, 'limit': 100},
      );
      result.addAll(res.dataList.map(JenisSimpanan.fromJson));
      final meta = res.page;
      if (meta == null || !meta.hasNext || page >= maxPages) break;
      page++;
    }
    return result;
  }

  // ------------------------------------------------------------ Penarikan

  /// `POST /pengajuan-tarik-simpanan`. Butuh PIN transaksi.
  ///
  /// Galat penting: 401 (PIN salah), 403 (status bukan Aktif), 400 (PIN belum
  /// diatur, rekening kosong, masih menunggu, di luar bulan, saldo kurang).
  Future<PengajuanTarik> submitTarik(PengajuanTarikDto dto) async {
    final res = await client.post(
      ApiConstants.pengajuanTarik,
      body: dto.toJson(),
    );
    return PengajuanTarik.fromJson(res.dataMap);
  }

  /// `GET /pengajuan-tarik-simpanan/my-tarik`, terbaru lebih dulu.
  Future<PengajuanPage<PengajuanTarik>> getTarikSaya({
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    final res = await _listSaya(ApiConstants.tarikSaya, page, limit, status);
    return (
      items: res.dataList.map(PengajuanTarik.fromJson).toList(),
      meta: res.page,
    );
  }

  Future<PengajuanTarik> getTarikDetail(String uuid) async {
    final res = await client.get('${ApiConstants.pengajuanTarik}/$uuid');
    return PengajuanTarik.fromJson(res.dataMap);
  }

  /// `DELETE` — server hanya mengizinkan saat masih "Menunggu".
  Future<void> batalkanTarik(String uuid) async {
    await client.delete('${ApiConstants.pengajuanTarik}/$uuid');
  }

  // ------------------------------------------------------------- Setoran

  /// `POST /pengajuan-simpanan` (multipart). Butuh PIN transaksi.
  Future<PengajuanSetoran> submitSetoran(PengajuanSetoranDto dto) async {
    final res = await client.postMultipart(
      ApiConstants.pengajuanSetoran,
      fields: dto.toFields(),
      files: dto.files,
    );
    return PengajuanSetoran.fromJson(res.dataMap);
  }

  /// `GET /pengajuan-simpanan/my-pengajuan`, terbaru lebih dulu.
  Future<PengajuanPage<PengajuanSetoran>> getSetoranSaya({
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    final res = await _listSaya(ApiConstants.setoranSaya, page, limit, status);
    return (
      items: res.dataList.map(PengajuanSetoran.fromJson).toList(),
      meta: res.page,
    );
  }

  Future<PengajuanSetoran> getSetoranDetail(String uuid) async {
    final res = await client.get('${ApiConstants.pengajuanSetoran}/$uuid');
    return PengajuanSetoran.fromJson(res.dataMap);
  }

  /// `DELETE` — "Menunggu" dihapus permanen; "Disetujui" yang aktif
  /// dinonaktifkan (setoran rutin berhenti).
  Future<void> batalkanSetoran(String uuid) async {
    await client.delete('${ApiConstants.pengajuanSetoran}/$uuid');
  }

  Future<ApiResponse> _listSaya(
    String path,
    int page,
    int limit,
    String? status,
  ) => client.get(
    path,
    query: {
      'page': page,
      'limit': limit,
      'status': ?status,
      'sortBy': 'created_at',
      'sortOrder': 'DESC',
    },
  );
}
