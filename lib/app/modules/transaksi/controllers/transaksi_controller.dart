import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/loan_service.dart';
import '../../../services/pembiayaan_service.dart';
import '../../../services/simpanan_service.dart';
import '../../loan/models/loan_record.dart';
import '../models/transaksi_item.dart';

/// Filter jenis transaksi di halaman Transaksi.
enum TransaksiFilter {
  semua('Semua'),
  setoran('Setoran'),
  penarikan('Penarikan'),
  angsuran('Angsuran');

  const TransaksiFilter(this.label);
  final String label;

  /// Nilai `jenis_transaksi` untuk server; `null` bila tidak menyaring
  /// mutasi simpanan di server.
  String? get jenisTransaksi => switch (this) {
    setoran => 'Setor',
    penarikan => 'Tarik',
    _ => null,
  };

  bool get includesSimpanan => this != angsuran;
  bool get includesAngsuran => this == semua || this == angsuran;
}

/// Garis waktu gabungan: mutasi simpanan (bertahap per halaman) dan angsuran
/// pinjaman yang sudah dibayar.
class TransaksiController extends GetxController {
  TransaksiController({
    required this.simpanan,
    required this.loan,
    required this.pembiayaan,
  });

  final SimpananService simpanan;
  final LoanService loan;
  final PembiayaanService pembiayaan;

  static const pageSize = 20;

  /// Pengajuan terbaru yang dicek angsurannya, per sumber (pinjaman dan
  /// kredit barang), untuk membatasi jumlah request.
  static const maxLoansForInstallments = 10;

  final filter = TransaksiFilter.semua.obs;

  final _simpanan = <TransaksiItem>[].obs;
  final _angsuran = <TransaksiItem>[].obs;

  /// Hasil terakhir yang berhasil per sumber; dipertahankan bila gagal.
  var _loanPaid = <TransaksiItem>[];
  var _goodsPaid = <TransaksiItem>[];

  /// true sejak awal agar shimmer langsung tampil.
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();

  /// Gagal memuat angsuran tidak mematikan daftar mutasi.
  final angsuranError = RxnString();
  final hasMore = false.obs;

  int _page = 0;
  bool _angsuranLoaded = false;

  /// Hanya hasil untuk muatan terbaru yang dipakai (ganti filter saat memuat).
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  /// Daftar yang tampil: gabungan terurut terbaru lebih dulu. Selama masih ada
  /// halaman mutasi berikutnya, angsuran yang lebih tua dari mutasi terlama
  /// yang sudah dimuat disembunyikan agar urutan waktu tidak berlubang.
  List<TransaksiItem> get items {
    final f = filter.value;
    final merged = <TransaksiItem>[
      if (f.includesSimpanan) ..._simpanan,
      if (f.includesAngsuran) ..._angsuran,
    ];
    if (f == TransaksiFilter.semua && hasMore.value) {
      final dates = _simpanan.map((e) => e.date).whereType<DateTime>();
      if (dates.isNotEmpty) {
        final oldest = dates.reduce((a, b) => a.isBefore(b) ? a : b);
        merged.removeWhere(
          (e) =>
              e.kind == TransaksiKind.angsuran &&
              e.date != null &&
              e.date!.isBefore(oldest),
        );
      }
    }
    merged.sort(
      (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
    );
    return merged;
  }

  /// Memuat dari awal. [refresh] (tarik-untuk-muat-ulang) juga mengambil ulang
  /// angsuran; tanpa itu, angsuran yang sudah termuat dipakai lagi.
  Future<void> load({bool refresh = false}) async {
    final gen = ++_generation;
    isLoading.value = true;
    error.value = null;
    _page = 0;
    _simpanan.clear();
    hasMore.value = false;
    final f = filter.value;

    await Future.wait([
      if (f.includesSimpanan) _loadSimpananPage(gen, first: true),
      if (f.includesAngsuran) _loadAngsuran(gen, force: refresh),
    ]);
    if (gen == _generation) isLoading.value = false;
  }

  void setFilter(TransaksiFilter value) {
    if (value == filter.value) return;
    filter.value = value;
    load();
  }

  /// Muat halaman mutasi berikutnya; abaikan bila tidak ada atau sedang jalan.
  Future<void> loadMore() async {
    if (!hasMore.value ||
        isLoading.value ||
        isLoadingMore.value ||
        !filter.value.includesSimpanan) {
      return;
    }
    isLoadingMore.value = true;
    try {
      await _loadSimpananPage(_generation, first: false);
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> _loadSimpananPage(int gen, {required bool first}) async {
    try {
      final result = await simpanan.getRiwayatSimpanan(
        page: _page + 1,
        limit: pageSize,
        jenisTransaksi: filter.value.jenisTransaksi,
      );
      if (gen != _generation) return;
      _page++;
      _simpanan.addAll(
        result.items
            .where((t) => t.isSetor || t.isTarik)
            .map(TransaksiItem.fromSimpanan),
      );
      hasMore.value = result.meta?.hasNext ?? false;
    } on ApiException catch (e) {
      if (gen == _generation && first) error.value = e.message;
      if (gen == _generation && !first) hasMore.value = true;
    } catch (_) {
      if (gen == _generation && first) {
        error.value = 'Terjadi kesalahan tak terduga.';
      }
    }
  }

  /// Angsuran lunas dari pinjaman dan kredit barang yang punya jadwal.
  /// Pengajuan yang detailnya gagal dimuat dilewati; satu sumber gagal tidak
  /// menghilangkan yang lain.
  Future<void> _loadAngsuran(int gen, {bool force = false}) async {
    if (_angsuranLoaded && !force) return;
    angsuranError.value = null;
    final results = await Future.wait([
      _attempt(_paidLoanInstallments),
      _attempt(_paidGoodsInstallments),
    ]);
    if (gen != _generation) return;
    final loans = results[0], goods = results[1];
    _loanPaid = loans.items ?? _loanPaid;
    _goodsPaid = goods.items ?? _goodsPaid;
    _angsuran.assignAll([..._loanPaid, ..._goodsPaid]);
    angsuranError.value = loans.error ?? goods.error;
    _angsuranLoaded = angsuranError.value == null;
  }

  Future<({List<TransaksiItem>? items, String? error})> _attempt(
    Future<List<TransaksiItem>> Function() fetch,
  ) async {
    try {
      return (items: await fetch(), error: null);
    } on ApiException catch (e) {
      return (items: null, error: e.message);
    } catch (_) {
      return (items: null, error: 'Terjadi kesalahan tak terduga.');
    }
  }

  Future<List<TransaksiItem>> _paidLoanInstallments() async {
    final list = await loan.getRiwayat(limit: 50);
    final details = await _details(
      list.items.where((l) => l.uuid != null && l.status.hasSchedule),
      (l) => loan.getRiwayatDetail(l.uuid!),
    );
    return [
      for (final d in details)
        for (final a in d.angsuran)
          if (_isDated(a)) TransaksiItem.fromInstallment(d, a),
    ];
  }

  Future<List<TransaksiItem>> _paidGoodsInstallments() async {
    final list = await pembiayaan.getRiwayat(limit: 50);
    final details = await _details(
      list.items.where((r) => r.uuid != null && r.loan.status.hasSchedule),
      (r) => pembiayaan.getRiwayatDetail(r.uuid!),
    );
    return [
      for (final d in details)
        for (final a in d.loan.angsuran)
          if (_isDated(a)) TransaksiItem.fromPembiayaan(d, a),
    ];
  }

  static bool _isDated(LoanInstallment a) => a.isPaid && a.tanggalBayar != null;

  Future<List<T>> _details<T extends Object>(
    Iterable<T> records,
    Future<T> Function(T record) fetch,
  ) async {
    final results = await Future.wait(
      records.take(maxLoansForInstallments).map((r) async {
        try {
          return await fetch(r);
        } catch (_) {
          return null;
        }
      }),
    );
    return results.nonNulls.toList();
  }

  /// Coba lagi hanya bagian angsuran.
  Future<void> retryAngsuran() => _loadAngsuran(_generation, force: true);
}
