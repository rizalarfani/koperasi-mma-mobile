import 'package:get/get.dart';

import '../data/local/session_storage.dart';
import '../core/errors/api_exception.dart';
import '../modules/login/models/auth_user.dart';
import '../modules/profile/models/user_profile.dart';
import 'user_service.dart';

/// Profil anggota yang sedang login, dipakai bersama oleh Home, Profil,
/// Data Pribadi, dan Ubah Data agar tidak mengambil ulang di tiap layar.
///
/// Pola "stale-while-revalidate": data lama tetap tampil selama pembaruan
/// berjalan; shimmer hanya muncul bila belum pernah ada data.
class SessionService {
  SessionService({
    required this.service,
    required this.storage,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final UserService service;
  final SessionStorage storage;
  final DateTime Function() _now;

  /// Jarak minimum antar muat ulang akibat foto gagal dimuat, supaya berkas
  /// yang memang hilang tidak memicu permintaan tanpa henti.
  static const photoRetryCooldown = Duration(minutes: 5);
  DateTime? _photoRetriedAt;

  final profile = Rxn<UserProfile>();
  final isLoading = false.obs;

  /// Pesan error pemuatan terakhir (`null` bila sukses / belum dimuat).
  final error = RxnString();

  Future<void>? _inflight;
  int _epoch = 0;

  /// Ringkasan user dari login yang tersimpan; dipakai selagi profil belum
  /// termuat agar header tidak kosong. `null` bila belum ada sesi.
  AuthUser? get savedLogin {
    final json = storage.user;
    return json == null ? null : AuthUser.fromJson(json);
  }

  /// Pilihan "sembunyikan saldo" (tombol mata di Home dan tab Simpanan).
  /// Satu nilai bersama agar kedua layar selalu sama; diingat walau aplikasi
  /// ditutup dan tidak direset oleh [clear].
  late final hideSaldo = storage.hideSaldo.obs;

  void toggleHideSaldo() {
    hideSaldo.toggle();
    storage.saveHideSaldo(hideSaldo.value);
  }

  /// Memuat profil. Tanpa [force], tidak melakukan apa-apa bila profil sudah
  /// ada. Panggilan bersamaan berbagi satu request.
  Future<void> load({bool force = false}) {
    if (!force && profile.value != null) return Future.value();
    return _inflight ??= _fetch().whenComplete(() => _inflight = null);
  }

  /// Dipanggil saat foto profil gagal dimuat: URL bertanda tangannya mungkin
  /// sudah kedaluwarsa, jadi ambil profil lagi untuk mendapat URL baru.
  Future<void> refreshExpiredPhoto() {
    final last = _photoRetriedAt;
    final now = _now();
    if (last != null && now.difference(last) < photoRetryCooldown) {
      return Future.value();
    }
    _photoRetriedAt = now;
    return load(force: true);
  }

  /// Mengganti profil di memori (mis. hasil `PATCH /users/me`).
  void update(UserProfile value) {
    profile.value = value;
    error.value = null;
  }

  /// Dipanggil saat login, logout, atau sesi berakhir.
  void clear() {
    _epoch++; // hasil request yang masih berjalan diabaikan
    _inflight = null;
    _photoRetriedAt = null;
    profile.value = null;
    error.value = null;
    isLoading.value = false;
  }

  Future<void> _fetch() async {
    final epoch = _epoch;
    isLoading.value = true;
    error.value = null;
    try {
      final result = await service.getMe();
      if (epoch == _epoch) profile.value = result;
    } on ApiException catch (e) {
      if (epoch == _epoch) error.value = e.message;
    } catch (_) {
      if (epoch == _epoch) {
        error.value = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
      }
    } finally {
      if (epoch == _epoch) isLoading.value = false;
    }
  }
}
