import 'package:get_storage/get_storage.dart';

/// Menyimpan sesi login (token, refresh token, ringkasan user) memakai
/// `get_storage`.
///
/// `GetStorage.init()` harus dipanggil sekali di `main()` sebelum kelas ini
/// dipakai. Pembacaan bersifat sinkron; penulisan mengembalikan `Future`
/// (selesai saat data sudah tertulis ke disk).
class SessionStorage {
  SessionStorage({GetStorage? box}) : _box = box ?? GetStorage();

  static const _kToken = 'auth_token';
  static const _kRefreshToken = 'auth_refresh_token';
  static const _kUser = 'auth_user';
  static const _kRemember = 'auth_remember';
  static const _kHideSaldo = 'pref_hide_saldo';

  final GetStorage _box;

  /// Pilihan "sembunyikan saldo" di Home. Ini preferensi perangkat, bukan
  /// bagian sesi, jadi sengaja tidak ikut dihapus oleh [clear].
  bool get hideSaldo => _box.read<bool>(_kHideSaldo) ?? false;

  Future<void> saveHideSaldo(bool value) => _box.write(_kHideSaldo, value);

  String? get token => _box.read<String>(_kToken);
  String? get refreshToken => _box.read<String>(_kRefreshToken);

  Map<String, dynamic>? get user {
    final value = _box.read(_kUser);
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  /// Pilihan "Ingat saya". Jika false, sesi dibuang saat app dibuka lagi.
  bool get remember => _box.read<bool>(_kRemember) ?? true;

  bool get hasSession => token?.isNotEmpty ?? false;

  Future<void> save({
    required String token,
    required String refreshToken,
    Map<String, dynamic>? user,
    bool remember = true,
  }) async {
    await _box.write(_kToken, token);
    await _box.write(_kRefreshToken, refreshToken);
    await _box.write(_kRemember, remember);
    if (user != null) await _box.write(_kUser, user);
  }

  Future<void> saveToken(String token) => _box.write(_kToken, token);

  Future<void> saveUser(Map<String, dynamic> user) => _box.write(_kUser, user);

  Future<void> clear() async {
    await _box.remove(_kToken);
    await _box.remove(_kRefreshToken);
    await _box.remove(_kUser);
    await _box.remove(_kRemember);
  }
}
