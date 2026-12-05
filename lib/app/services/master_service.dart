import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../core/errors/api_exception.dart';
import '../modules/home/models/home_banner.dart';
import '../modules/register/models/bank.dart';
import '../modules/register/models/terms_conditions.dart';

/// Data master dan konten publik, semuanya tanpa token: banner, bank, dan
/// syarat & ketentuan (`/banners`, `/master-bank`, `/terms-conditions/active`).
class MasterService {
  final ApiClient client;

  MasterService({required this.client});

  /// `GET /banners` — publik (tanpa token). Hanya banner aktif yang punya
  /// gambar, urut `position` (tanpa posisi ditaruh di akhir).
  Future<List<HomeBanner>> getBanners() async {
    const limit = 10;
    const maxPages = 10; // pengaman agar tidak berputar tanpa akhir
    final banners = <HomeBanner>[];
    var page = 1;
    while (true) {
      final res = await client.get(
        ApiConstants.banners,
        query: {'page': page, 'limit': limit},
        auth: false,
      );
      banners.addAll(res.dataList.map(HomeBanner.fromJson));
      final meta = res.page;
      if (meta == null || !meta.hasNext || page >= maxPages) break;
      page++;
    }
    return banners.where((b) => b.isDisplayable).toList()..sort(
      (a, b) => (a.position ?? 1 << 30).compareTo(b.position ?? 1 << 30),
    );
  }

  /// `GET /master-bank` — publik (tanpa token), jadi bisa dipanggil saat
  /// registrasi sebelum pengguna login. Bank aktif, urut nama.
  ///
  /// Semua halaman diambil (backend membatasi ukuran halaman); bank tanpa
  /// nama atau yang dinonaktifkan dibuang.
  Future<List<Bank>> getBanks({String? search}) async {
    const limit = 25; // sama dengan contoh di Postman collection
    const maxPages = 20; // pengaman agar tidak berputar tanpa akhir
    final banks = <Bank>[];
    var page = 1;
    while (true) {
      final res = await client.get(
        ApiConstants.banks,
        query: {
          'page': page,
          'limit': limit,
          'is_active': 'true',
          'sortBy': 'nama_bank',
          'sortOrder': 'asc',
          'search': search,
        },
        auth: false,
      );
      banks.addAll(res.dataList.map(Bank.fromJson));
      final meta = res.page;
      if (meta == null || !meta.hasNext || page >= maxPages) break;
      page++;
    }
    return banks.where((b) => b.isSelectable).toList();
  }

  /// `GET /terms-conditions/active` — publik (tanpa token).
  ///
  /// Mengembalikan `null` bila belum ada syarat & ketentuan aktif (404).
  Future<TermsConditions?> getActiveTerms() async {
    try {
      final res = await client.get(ApiConstants.termsActive, auth: false);
      final terms = TermsConditions.fromJson(res.dataMap);
      return terms.hasContent ? terms : null;
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }
}
