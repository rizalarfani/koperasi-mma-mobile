import '../core/errors/api_exception.dart';
import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../data/network/api_response.dart';
import '../modules/loan/dto/pengajuan_pinjaman_dto.dart';
import '../modules/loan/dto/simulasi_pinjaman_dto.dart';
import '../modules/loan/models/loan_application.dart';
import '../modules/loan/models/loan_product.dart';
import '../modules/loan/models/loan_record.dart';
import '../modules/loan/models/loan_simulation.dart';

/// Produk, simulasi, dan pengajuan pinjaman (`/produk-pinjaman`, `/pinjaman/*`).
class LoanService {
  final ApiClient client;

  LoanService({required this.client});

  /// `GET /produk-pinjaman` — semua halaman; produk dengan data tidak lengkap
  /// dibuang.
  Future<List<LoanProduct>> getProducts() async {
    const limit = 50;
    const maxPages = 10; // pengaman agar tidak berputar tanpa akhir
    final products = <LoanProduct>[];
    var page = 1;
    while (true) {
      final res = await client.get(
        ApiConstants.produkPinjaman,
        query: {'page': page, 'limit': limit},
      );
      for (final json in res.dataList) {
        final product = LoanProduct.tryParse(json);
        if (product != null) products.add(product);
      }
      final meta = res.page;
      if (meta == null || !meta.hasNext || page >= maxPages) break;
      page++;
    }
    return products;
  }

  /// `POST /pinjaman/simulasi` — perhitungan resmi dari server.
  ///
  /// Galat 400 (di luar plafon / tenor) dan 404 (produk) dilempar sebagai
  /// [ApiException]. Respons tanpa angka inti juga dianggap galat.
  Future<LoanSimulation> simulate(
    LoanProduct product,
    SimulasiPinjamanDto dto,
  ) async {
    final res = await client.post(
      ApiConstants.simulasiPinjaman,
      body: dto.toJson(),
    );
    final simulation = LoanSimulation.tryParse(product, res.dataMap);
    if (simulation == null) {
      throw ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Respons simulasi tidak valid. Silakan coba lagi.',
      );
    }
    return simulation;
  }

  /// `POST /pinjaman/pengajuan` (multipart). Butuh PIN transaksi.
  ///
  /// Galat penting dari server: 403 (status bukan Aktif), 400 (PIN belum
  /// diatur / masih ada pengajuan menunggu), 401 (PIN salah).
  Future<LoanApplication> submit(PengajuanPinjamanDto dto) async {
    final res = await client.multipart(
      'POST',
      ApiConstants.pengajuanPinjaman,
      fields: dto.toFields(),
      files: dto.files,
    );
    return LoanApplication.fromJson(res.dataMap);
  }

  /// `GET /pinjaman/riwayat` — pengajuan "Dana Tunai" milik anggota, terbaru
  /// lebih dulu. [status] menyaring `status_pengajuan` (mis. `Disetujui`).
  Future<({List<LoanRecord> items, PageMeta? meta})> getRiwayat({
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    final res = await client.get(
      ApiConstants.riwayatPinjaman,
      query: {
        'page': page,
        'limit': limit,
        'status_pengajuan': ?status,
        'sortBy': 'created_at',
        'sortOrder': 'DESC',
      },
    );
    return (
      items: res.dataList.map(LoanRecord.fromJson).toList(),
      meta: res.page,
    );
  }

  /// `GET /pinjaman/riwayat/{uuid}` — detail lengkap beserta jadwal angsuran.
  /// 404 bila pengajuan bukan milik anggota ini.
  Future<LoanRecord> getRiwayatDetail(String uuid) async {
    final res = await client.get('${ApiConstants.riwayatPinjaman}/$uuid');
    return LoanRecord.fromJson(res.dataMap);
  }
}
