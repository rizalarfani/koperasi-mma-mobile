# Rencana Implementasi Firebase — Analytics, Crashlytics, FCM (Flutter Android)

Status: **usulan, menunggu review** (belum ada kode yang diubah). Disusun 2026-11-19, diperbarui setelah cakupan dibatasi.

## 0. Cakupan

**Dikerjakan:** sisi Flutter untuk **Android** saja.
**Ditunda (sengaja, bukan terlewat):**

- **Backend `../API-KOPERASI`** — tidak disentuh. Belum ada endpoint token perangkat, kotak masuk notifikasi, ataupun pengiriman FCM (hanya stub `src/utils/notification.js` yang me-log).
- **iOS** — tanpa APNs, entitlement, CocoaPods, atau uji perangkat Apple. Firebase hanya aktif di Android (lihat 4).
- **Layar Notifikasi dari API** — tetap data contoh sampai backend siap.

Konsekuensinya: push **belum bisa dikirim ke anggota tertentu**. Di sisi app, yang bisa dibangun dan diuji penuh adalah penerimaan dan penanganan push (lewat Firebase Console), Crashlytics, dan Analytics.

## 1. Ringkasan

| Fitur | Isi pada cakupan ini |
|---|---|
| **Crashlytics** | Laporan crash dan error non-fatal dari perangkat anggota |
| **Analytics** | `screen_view` otomatis + sedikit event alur penting; **tanpa data pribadi** |
| **FCM** | Izin notifikasi, token (dicetak di log debug), penanganan pesan saat app terbuka / di latar / mati, ketukan membuka layar Notifikasi. Token belum dikirim ke backend. |

Tiga hal yang menentukan rencana (hasil pemeriksaan, bukan dugaan):

1. **Versi terbaru paket Firebase tidak bisa dipakai.** Per 2026-11-19, `firebase_core 5.2.0`, `firebase_messaging 17.1.0`, `firebase_crashlytics 6.1.0`, `firebase_analytics 13.1.0` mensyaratkan Flutter ≥ 3.44 / Dart ^3.12; proyek ini Flutter 3.38.10 / Dart 3.10.9 (masalah yang sama dengan `fluttertoast`, lihat AGENTS.md). Dry-run `flutter pub add` menghasilkan set yang cocok: **`firebase_core ^5.1.0`, `firebase_analytics ^13.0.1`, `firebase_crashlytics ^6.0.1`, `firebase_messaging ^17.0.1`**. Naikkan bersama Flutter nanti.
2. **Application ID masih `com.example.koperasi`.** Aplikasi Firebase terikat pada ID ini; mengganti setelah mendaftar berarti mendaftar ulang dan mengganti `google-services.json`. Putuskan ID final **sebelum** membuat aplikasi Android di Firebase.
3. **Tanpa backend, tidak ada cara mengarahkan push ke satu anggota.** Pengujian memakai Firebase Console ("Send test message" ke token di log debug).

## 2. Kondisi saat ini (hasil membaca kode)

- `pubspec.yaml`: tidak ada paket Firebase. `main.dart`: `GetStorage.init()` → `AppConfig.injectDependency()` → `runApp`. Tidak ada handler error global.
- Android: Gradle Kotlin DSL (AGP 8.11.1, Kotlin 2.2.20), `minSdk` dari Flutter (24), belum ada plugin Google Services dan belum ada `google-services.json`. Build release masih ditandatangani kunci debug.
- Platform `web` ada hanya untuk preview (`.claude/launch.json`); Firebase **tidak** diinisialisasi di web.
- Layar Notifikasi (`modules/notification`) sudah ada: tab Transaksi/Informasi, penanda belum dibaca, detail. Seluruh datanya hardcode di `NotificationController`. Badge notifikasi di Home sengaja dihapus (belum ada API).
- Logout: `AuthService.logout()` selalu membersihkan sesi di `finally`; sesi berakhir (`ApiClient.onSessionExpired`) membersihkan sesi tanpa memanggil API.
- Alat di mesin: `flutter`, `java 17`, `npm` ada; **`firebase` CLI dan `flutterfire` tidak terdeteksi** (hanya perlu bila memilih K3 jalur CLI).

## 3. Keputusan yang saya butuhkan

Bila tidak ada keberatan, saya pakai kolom *Rekomendasi*.

| # | Keputusan | Rekomendasi |
|---|---|---|
| K1 | Application ID Android final | ID domain milik koperasi, mis. `id.<domain>.koperasi`. Cukup ubah `applicationId` di `app/build.gradle.kts` (biarkan `namespace` dan paket `MainActivity` agar perubahan kecil). Pemilik proyek yang memutuskan. |
| K2 | Proyek Firebase: satu atau dua (dev + prod)? | **Satu proyek**; koleksi data dimatikan di build debug (5.1). Dua proyek butuh flavor yang belum ada. |
| K3 | Cara memasang konfigurasi | **Jalur CLI:** `flutterfire configure --platforms=android` (perlu memasang `firebase-tools` dan `flutterfire_cli`; membuat `firebase_options.dart` dan `google-services.json`, serta menambah plugin Gradle). **Jalur manual:** unduh `google-services.json` dari Console, tambah plugin Gradle sendiri, `Firebase.initializeApp()` tanpa opsi; tanpa alat tambahan. Saya condong ke jalur CLI (lebih kecil kemungkinan salah); jalur manual juga layak untuk Android saja. |
| K4 | Notifikasi saat app **terbuka** | Tanpa paket baru: toast di dalam app. `flutter_local_notifications` (22.3.3 cocok dengan Flutter ini) hanya ditambah bila ingin banner sistem saat foreground. |
| K5 | Kapan meminta izin notifikasi (Android 13+) | Sekali, setelah login berhasil dan Home tampil, bukan saat app pertama dibuka. Bila ditolak: tidak diminta lagi otomatis. |
| K6 | Persetujuan analitik (UU PDP) | Analytics aktif default; sakelar "Bantu tingkatkan aplikasi" di Profil menyusul bila pengelola koperasi menghendaki. |
| K7 | Ketukan notifikasi membuka apa | `/notification` (daftar). Detail per item menunggu data dari API. |

Ikon notifikasi Android harus **putih polos transparan** (ikon peluncur akan tampil sebagai kotak abu-abu). Perlu aset dari desainer; sementara dipakai siluet sederhana.

## 4. Arsitektur (mengikuti konvensi proyek)

Tidak ada lapisan atau modul baru: tiga service di `services/` (satu file per domain), didaftarkan di `config/app_config.dart` dan ditambahkan ke `test/di_registration_test.dart`. Inisialisasi Firebase di `main.dart` **sebelum** `AppConfig.injectDependency()`.

```
lib/
  main.dart                        Firebase.initializeApp, handler error global, background handler FCM
  app/
    config/
      app_config.dart              (ubah) daftarkan service baru
      firebase_options.dart        (baru bila K3 = CLI)
    services/
      crash_service.dart           (baru) user id, kunci kustom, recordError non-fatal, penyaring error
      analytics_service.dart       (baru) event bertipe, user id/properti, route observer
      push_service.dart            (baru) izin, token, pesan foreground/tap/terminated, tujuan tertahan
    core/utils/app_utils.dart      (ubah kecil) runWithLoading melapor error tak terduga ke CrashService
```

Prinsip desain:

- **Firebase aktif hanya di Android:** `!kIsWeb && defaultTargetPlatform == TargetPlatform.android`. Selain itu (web preview, iOS, tes) semua service menjadi no-op, sehingga app tetap jalan di platform yang belum dikonfigurasi.
- **Semua panggilan Firebase terbungkus try/catch.** Kegagalan analitik/crash/push tidak boleh memunculkan error ke pengguna.
- Titik sambung untuk tes berupa **parameter constructor berupa fungsi/stream** (mis. `logEvent`, `getToken`, `onMessage`), bukan kelas abstrak baru. Tes menyuntikkan perekam, seperti `ToastRecorder`.
- Controller yang perlu mencatat event menerima `analytics` lewat constructor/binding (konvensi #1); hanya controller yang memang punya event di Fase 2.
- Handler pesan latar belakang FCM adalah fungsi top-level `@pragma('vm:entry-point')` yang hanya memanggil `Firebase.initializeApp()`; ia tidak boleh memakai GetX atau `getIt` (berjalan di isolate terpisah). Pesan ber-`notification` sudah ditampilkan sistem.

## 5. Fase

Urutan dipilih dari yang paling murah dan paling melindungi pekerjaan berikutnya. Tiap fase dapat dites dan dipakai sendiri.

### Fase 0 — Prasyarat (Anda; memblokir Fase 1)
1. Jawab K1–K7.
2. Buat proyek Firebase di Console dan aktifkan Google Analytics untuk proyek itu.
3. Daftarkan aplikasi **Android** dengan Application ID final. SHA-1 tidak diperlukan untuk fitur ini.
4. Bila K3 = CLI: `npm i -g firebase-tools`, `dart pub global activate flutterfire_cli`. Bila manual: unduh `google-services.json`.
5. Cadangkan `android/`, `pubspec.yaml`, `pubspec.lock`, `lib/main.dart` (proyek ini bukan repo git). Saya lakukan di awal Fase 1.

### Fase 1 — Fondasi Firebase + Crashlytics (≈ 1 hari)
1. `pubspec.yaml`: `firebase_core ^5.1.0`, `firebase_crashlytics ^6.0.1` (paket baru; disetujui lewat plan ini).
2. **Android:** ubah `applicationId` (K1); plugin `com.google.gms.google-services` dan `com.google.firebase.crashlytics` di `settings.gradle.kts` (versi dicek terhadap dokumentasi FlutterFire saat mengerjakan, bukan ditebak) dan diterapkan di `app/build.gradle.kts`; `google-services.json` di `android/app/`.
3. `main.dart`: inisialisasi (hanya Android), `FlutterError.onError = recordFlutterFatalError`, `PlatformDispatcher.instance.onError` → `recordError(fatal: true)`. Koleksi **hanya di release** (`kReleaseMode`), bisa dipaksa dengan `--dart-define=FIREBASE_COLLECT_IN_DEBUG=true` untuk pengujian.
4. `CrashService`:
   - `setUserIdentifier(uuid)` setelah login/pemulihan sesi, dikosongkan saat logout/sesi berakhir. **Hanya uuid** (bukan NIPY/email); perlu dipastikan `AuthUser` memuat uuid.
   - Kunci kustom: `route` aktif, `app_version`.
   - **Penyaring non-fatal:** dicatat → `INVALID_RESPONSE`, 5xx, dan error non-`ApiException` (bug). **Tidak dicatat** → `NO_CONNECTION`, `TIMEOUT`, 400/401/403/404 (kondisi normal, hanya bising). Pemanggilnya `AppUtils.runWithLoading` (blok `catch`) dan blok `catch (_)` yang kini menelan error diam-diam (mis. `OnboardingController._restoreSession`).
5. Verifikasi manual: tombol sementara `FirebaseCrashlytics.instance.crash()` di build release → buka ulang app → crash muncul di Console (beberapa menit). **Tombol dihapus sebelum selesai.**

**Selesai bila:** `flutter analyze` bersih; tes baru lulus; `flutter build apk --debug` berhasil; crash uji terlihat di Console dari perangkat Android nyata; web preview tetap jalan (Firebase dilewati).

### Fase 2 — Analytics (≈ 1 hari)
1. `firebase_analytics ^13.0.1`. Aturan koleksi sama dengan Crashlytics (hanya release, kecuali dipaksa).
2. `screen_view` otomatis: `GetMaterialApp(navigatorObservers: [analytics.observer])`. Nama layar = nama rute (`/home`, `/otp`, …). Pastikan `nameExtractor` **tidak** membawa `settings.arguments` (di sana ada `registration_token`). Bottom sheet/dialog tidak tercatat (bukan `PageRoute`).
3. `setUserId(uuid)` setelah login/pemulihan sesi, `setUserId(null)` saat logout/sesi berakhir. Properti pengguna rendah-kardinalitas: `role`, `status_keanggotaan`.
4. Event (snake_case, ≤ 40 karakter; daftar sengaja pendek):

| Event | Dipicu di | Parameter |
|---|---|---|
| `login` | `LoginController` sukses | — |
| `logout` | `ProfileController.logout` | — |
| `register_step` | tiap langkah registrasi sukses | `step` (1–6) |
| `register_complete` | langkah 6 sukses | — |
| `otp_resend` | kirim ulang OTP | — |
| `profile_update` | simpan Ubah Data Diri sukses | `changed_count` |
| `profile_photo_change` | ganti foto sukses | — |
| `member_card_view` | Kartu Anggota terbuka | — |
| `saldo_detail_open` | sheet Rincian Simpanan | — |
| `push_permission` | hasil izin notifikasi | `result` (`granted`/`denied`) |
| `notification_open` | ketuk notifikasi push | `source` = `push` |

5. **Aturan privasi (diuji):** tidak ada nama, email, NIPY, nomor HP, NIK, alamat, nominal saldo/transaksi, token, atau pesan error mentah di parameter maupun properti. Tes menegaskan setiap helper hanya menghasilkan kunci dari daftar putih.
6. Verifikasi: DebugView di Console (build debug dengan `FIREBASE_COLLECT_IN_DEBUG=true` dan `adb shell setprop debug.firebase.analytics.app <applicationId>`).

**Selesai bila:** event dan `screen_view` tampak di DebugView; tes daftar-putih dan gating lulus.

### Fase 3 — FCM di app, Android (≈ 1,5 hari)
Diuji **tanpa backend** lewat Firebase Console → Cloud Messaging → "Send test message" ke token yang dicetak di log debug (hanya debug; token tidak di-log di release).

1. `firebase_messaging ^17.0.1` (+ `flutter_local_notifications` hanya bila K4 menghendaki).
2. **Manifest:** `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>`; `meta-data` ikon kecil, warna (`AppColors.primary` = `#681727`), dan channel default. Channel berprioritas tinggi dibuat di `MainActivity.kt` (beberapa baris, tanpa paket tambahan). Izin runtime Android 13+ lewat `requestPermission()`, diverifikasi di perangkat Android 13+.
3. `PushService`:
   - `init()` dipanggil setelah login dan setelah sesi dipulihkan (`OnboardingController`), bukan di `main`: izin (K5) → ambil token → cetak di log debug. **Belum ada pengiriman ke backend**; titik penyambungnya disiapkan (satu fungsi yang nanti diisi) tanpa memanggil API.
   - **Logout dan sesi berakhir:** `FirebaseMessaging.deleteToken()` lokal (gagal diabaikan, tidak boleh menghambat logout), agar akun berikutnya di perangkat yang sama mendapat token baru.
   - Foreground (`onMessage`): toast di dalam app (K4).
   - Ketukan saat background (`onMessageOpenedApp`) dan saat app mati (`getInitialMessage`): buka `/notification` (K7). Untuk app mati, tujuan **ditahan** sampai pemulihan sesi selesai dan Home tampil, lalu dijalankan sekali; tanpa sesi valid dibuang (tidak pernah menavigasi ke layar terproteksi).
4. Teks notifikasi berbahasa Indonesia, dari pengirim.

**Selesai bila:** pesan uji dari Console muncul untuk tiga keadaan (foreground, background, mati) di perangkat Android, ketukan membuka layar Notifikasi, dan logout menghapus token lokal.

## 6. Pengujian (wajib, sesuai AGENTS.md)

Tidak ada jaringan, Firebase, atau `sleep` sungguhan di tes; data fiktif.

| Lapisan | Yang diuji |
|---|---|
| Crash | penyaring: `NO_CONNECTION`/`TIMEOUT`/4xx **tidak** dicatat, 5xx/`INVALID_RESPONSE`/error tak dikenal dicatat; user id diisi saat login dan dikosongkan saat logout/sesi berakhir; no-op saat dinonaktifkan |
| Analytics | nama event ≤ 40 karakter dan snake_case; parameter hanya dari daftar putih (tidak ada email/NIPY/nominal); gating aktif/nonaktif; user id hanya uuid |
| Push | pemetaan data pesan → tujuan (data kosong/aneh tetap ke `/notification`); tujuan ditahan sampai sesi siap, dijalankan sekali, dibuang tanpa sesi; izin ditolak tidak melempar; `deleteToken` dipanggil saat logout dan kegagalannya tidak menghambat logout |
| Controller | `ProfileController.logout` tetap membersihkan sesi dan pindah ke login walau `deleteToken` gagal; `LoginController` memicu `PushService.init` dan event `login` hanya saat sukses (celah tes yang diketahui: `LoginController` belum punya tes, ditambahkan untuk bagian yang disentuh) |
| DI | tambahkan `CrashService`, `AnalyticsService`, `PushService` ke `registered()` |

Setiap tes baru harus gagal bila kodenya dirusak sementara (diperiksa satu per satu). `test/widget_test.dart` tetap gagal sejak awal (diketahui).

**Tidak bisa diuji otomatis (verifikasi manual di perangkat Android):** inisialisasi Firebase, izin sistem, kedatangan push di tiga keadaan, ketukan notifikasi, crash nyata, DebugView. Laporan tiap fase menyebut mana yang sudah dan belum dicoba.

## 7. Risiko dan hal yang belum diverifikasi

- **Belum dibangun:** kecocokan paket terpilih dengan Flutter 3.38.10 baru dibuktikan oleh resolver pub (dry-run), belum lewat `flutter build apk`. Itu pemeriksaan pertama Fase 1.
- **Emulator:** FCM butuh emulator dengan Google Play services (image "Google APIs/Play"). Perangkat Android fisik paling andal untuk uji push.
- **Web preview:** Firebase dilewati, tetapi paket `firebase_*_web` ikut ter-compile; perlu uji sekali agar preview tidak pecah.
- **Build iOS bisa terganggu:** kode melewati Firebase di iOS, tetapi paketnya tetap ikut di-build. Firebase iOS SDK kemungkinan meminta deployment target lebih tinggi dari 13.0 saat `pod install`, yang bisa memecah build iOS sampai konfigurasi iOS dikerjakan. Belum dicoba (CocoaPods tidak terpasang di mesin ini); bila build iOS masih dipakai, ini diperiksa di Fase 1.
- **Build release memakai kunci debug:** tidak menghalangi FCM/Crashlytics, tetapi laporan dari build debug-signed bercampur dengan rilis nyata; jaga koleksi debug mati (K2).
- **Obfuscation:** bila nanti memakai `--obfuscate --split-debug-info`, simbol harus diunggah (`firebase crashlytics:symbols:upload`); belum diperlukan sekarang.

## 8. Ringkasan jadwal

| Fase | Isi | Perkiraan | Bergantung pada |
|---|---|---|---|
| 0 | Prasyarat & keputusan (Anda) | ≈ 0,5 hari | — |
| 1 | Firebase + Crashlytics | ≈ 1 hari | 0 |
| 2 | Analytics | ≈ 1 hari | 1 |
| 3 | FCM di app | ≈ 1,5 hari | 1 |

Total ≈ 3,5–4 hari kerja untuk sisi app Android.

## 9. Ditunda untuk nanti (catatan singkat, belum dirancang)

- **Backend:** token perangkat per user, kotak masuk notifikasi, pengiriman FCM menggantikan stub `sendNotification`. Dua hal yang perlu diingat saat dirancang: token harus dihapus saat logout, dan satu token hanya boleh milik satu user (perangkat bersama, sesi berakhir).
- **App setelah backend ada:** kirim token ke API, ganti data contoh `NotificationController`, badge notifikasi Home.
- **iOS:** APNs key, capability Push Notifications dan Background Modes, `GoogleService-Info.plist`, skrip dSYM, deployment target.

## 10. Dokumentasi yang diperbarui saat selesai

- `AGENTS.md`: Stack (paket Firebase dan versi yang dipatok beserta alasannya), Arsitektur (tiga service baru, aturan "Firebase hanya aktif di Android"), bagian *Tertunda* (iOS dan backend FCM).
- `docs/rencana-implementasi-api.md`: catatan bahwa Notifikasi masih menunggu backend (pertanyaan terbuka #8).
