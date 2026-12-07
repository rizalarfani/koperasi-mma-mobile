import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../services/master_service.dart';
import '../../../services/simpanan_service.dart';
import '../../login/models/auth_user.dart';
import '../../profile/models/user_profile.dart';
import '../../../services/session_service.dart';
import '../models/home_banner.dart';
import '../models/saldo_simpanan.dart';
import '../models/transaksi_simpanan.dart';
import '../views/widgets/saldo_detail_sheet.dart';

class HomeController extends GetxController {
  final SimpananService simpanan;
  final MasterService master;

  /// Jeda perpindahan otomatis carousel banner (bisa diubah di tes).
  final Duration autoPlayInterval;

  HomeController({
    required this.simpanan,
    required this.master,
    required this.session,
    this.autoPlayInterval = const Duration(seconds: 5),
  });

  final SessionService session;

  // ------------------------------------------------------------- Header

  /// Profil lengkap (`GET /users/me`), dibagi dengan halaman Profil.
  Rxn<UserProfile> get profile => session.profile;

  /// Data login yang tersimpan; dipakai selagi profil belum termuat agar
  /// header tidak kosong.
  AuthUser? get _cachedUser => session.savedLogin;

  String? get userName =>
      profile.value?.namaLengkap ?? _cachedUser?.namaLengkap;
  String? get memberRole => profile.value?.roleName ?? _cachedUser?.role;
  String? get memberNumber => profile.value?.nipy ?? _cachedUser?.nipy;

  /// Header baru perlu shimmer bila belum ada data apa pun (profil maupun login).
  bool get hasHeaderData =>
      profile.value != null || _cachedUser?.namaLengkap != null;

  // -------------------------------------------------------------- Saldo

  /// Ringkasan saldo (`GET /simpanan/saldo`); total di kartu = `meta.total_saldo`.
  final saldo = Rxn<SaldoSummary>();
  final isLoadingSaldo = true.obs;
  final saldoError = RxnString();

  /// Nominal saldo di kartu disamarkan (tombol mata). Dibagi dengan tab
  /// Simpanan lewat [SessionService].
  RxBool get hideSaldo => session.hideSaldo;

  void toggleSaldoVisibility() => session.toggleHideSaldo();

  // ---------------------------------------------------------- Transaksi

  /// Jumlah transaksi terakhir yang ditampilkan di Home.
  static const transaksiLimit = 5;

  final transaksi = <TransaksiSimpanan>[].obs;
  final isLoadingTransaksi = true.obs;
  final transaksiError = RxnString();

  // ------------------------------------------------------------ Banner

  /// Banner dari `GET /banners` (aktif, urut posisi).
  final banners = <HomeBanner>[].obs;

  /// true sejak awal agar shimmer langsung tampil (tanpa kedipan kosong).
  final isLoadingBanners = true.obs;
  final bannersError = RxnString();

  final bannerIndex = 0.obs;
  final pageController = PageController();
  Timer? _autoPlay;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  /// Memuat ulang seluruh Home (juga dipakai tarik-untuk-muat-ulang).
  /// Tiap bagian punya state sendiri, jadi satu yang gagal tidak mengganggu
  /// yang lain.
  Future<void> refreshAll() => Future.wait([
    session.load(force: true),
    loadBanners(),
    loadSaldo(),
    loadTransaksi(),
  ]);

  Future<void> loadSaldo() async {
    if (!_inFlight.add('saldo')) return;
    isLoadingSaldo.value = true;
    saldoError.value = null;
    try {
      saldo.value = await simpanan.getSaldo();
    } on ApiException catch (e) {
      saldoError.value = e.message;
    } catch (_) {
      saldoError.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      _inFlight.remove('saldo');
      isLoadingSaldo.value = false;
    }
  }

  /// Ketuk kartu saldo: tampilkan rincian per jenis simpanan. Bila saldo belum
  /// ada (gagal dimuat), coba muat ulang.
  void openSaldoDetail() {
    final summary = saldo.value;
    if (summary == null) {
      loadSaldo();
      return;
    }
    Get.bottomSheet(
      SaldoDetailSheet(summary: summary, onClose: Get.back),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x661E1019), // sama dengan sheet lain
    );
  }

  Future<void> loadTransaksi() async {
    if (!_inFlight.add('transaksi')) return;
    isLoadingTransaksi.value = true;
    transaksiError.value = null;
    try {
      final result = await simpanan.getRiwayatSimpanan(limit: transaksiLimit);
      final shown = result.items.where((t) => t.isDisplayable).toList()
        ..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
      transaksi.assignAll(shown);
    } on ApiException catch (e) {
      transaksiError.value = e.message;
    } catch (_) {
      transaksiError.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      _inFlight.remove('transaksi');
      isLoadingTransaksi.value = false;
    }
  }

  // `isLoading*` bernilai true sejak awal (agar shimmer langsung tampil), jadi
  // penjagaan "sedang berjalan" (hindari request ganda saat tarik-untuk-muat-
  // ulang) memakai penanda terpisah.
  final _inFlight = <String>{};

  Future<void> loadBanners() async {
    isLoadingBanners.value = true;
    bannersError.value = null;
    try {
      banners.assignAll(await master.getBanners());
    } on ApiException catch (e) {
      bannersError.value = e.message;
    } catch (_) {
      bannersError.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoadingBanners.value = false;
    }
    // Daftar baru → mulai dari banner pertama.
    bannerIndex.value = 0;
    if (pageController.hasClients) pageController.jumpToPage(0);
    _restartAutoPlay();
  }

  void onBannerChanged(int index) {
    bannerIndex.value = index;
    _restartAutoPlay(); // geser manual → hitung ulang jeda
  }

  void _restartAutoPlay() {
    _autoPlay?.cancel();
    if (banners.length < 2) return;
    _autoPlay = Timer.periodic(autoPlayInterval, (_) {
      if (!pageController.hasClients) return;
      pageController.animateToPage(
        (bannerIndex.value + 1) % banners.length,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void onClose() {
    _autoPlay?.cancel();
    pageController.dispose();
    super.onClose();
  }

  static String formatRupiah(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp. $buf';
  }
}
