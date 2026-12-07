class AppConstants {
  static const String appName = 'Koperasi Harkat';
  static const String version = '1.0.0';

  /// Jumlah langkah pada alur registrasi (untuk step indicator).
  static const int registerTotalSteps = 6;

  /// Skor kekuatan password minimum (0–4) agar lanjut di langkah buat
  /// password. Skor dihitung di `CreatePasswordController`.
  static const int minPasswordScore = 3;

  /// Server menolak password < 6 karakter; ini batas bawah mutlak.
  static const int minPasswordLength = 6;

  /// PIN transaksi: tepat 6 digit angka (server menolak selain itu).
  static const int pinLength = 6;

  /// Biaya admin penarikan simpanan. Konstanta di server
  /// (`DEFAULT_BIAYA_ADMIN`) yang tidak dikirim API sebelum pengajuan, dan
  /// bisa diubah koperasi saat menyetujui, jadi di UI selalu disebut perkiraan.
  static const int biayaAdminTarik = 20000;

  /// Pengganti nominal saat saldo disembunyikan (tombol mata di Home dan
  /// tab Simpanan).
  static const String maskedSaldo = 'Rp. ••••••';

  /// Role yang boleh masuk lewat aplikasi anggota ini.
  static const Set<String> allowedRoles = {'Anggota'};
}
