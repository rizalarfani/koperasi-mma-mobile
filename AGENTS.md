# AGENTS.md — panduan awal untuk AI

Baca file ini **sebelum mengubah apa pun**, terutama di percakapan baru setelah konteks habis.
Detail fitur, pemetaan view → endpoint, dan keputusan lama ada di `docs/rencana-implementasi-api.md`; jangan menduplikasinya di sini.

## Ringkasan

Aplikasi anggota **Koperasi** (Flutter, Android/iOS). Backend REST ada di repo terpisah `../API-KOPERASI` (Node/Express), default `http://localhost:5000/api/v1`.

- Sudah jalan: login, sesi, logout, lupa password, registrasi 6 langkah, profil (semua field yang boleh diubah anggota) dan foto, kartu anggota (QR, unduh sebagai gambar), home, Keamanan (atur/ubah PIN, ubah password). Tab bottom nav: Simpan (saldo, Setor Rutin, Tarik Dana, "Pengajuan saya"), Pinjam (segmen Dana Tunai dan Kredit Barang), Transaksi (mutasi simpanan + angsuran lunas pinjaman dan kredit barang).
- Belum: notifikasi (data contoh, sengaja dibiarkan), daftar departemen dari API, pelunasan dipercepat (ditunda; pembayaran lewat potong gaji).

## Stack

- Flutter 3.38.10 / Dart 3.10.9. State dan routing: **GetX**. DI: **get_it** (`getIt`).
- HTTP: paket **`http`** (bukan Dio). Penyimpanan lokal: **`get_storage`** (bukan shared_preferences).
- Notifikasi: **fluttertoast `^9.0.0`** (versi 10.x butuh Flutter ≥ 3.44).
- Lainnya: google_fonts, shimmer, qr_flutter, signature, image_picker, gal (menyimpan gambar kartu ke galeri).

## Arsitektur

```
lib/app/
  config/app_config.dart   wiring DI: mendaftarkan SessionStorage, ApiClient, semua service
  core/                    dipakai lintas modul: components/ constants/ errors/ theme/ utils/
  data/network/            ApiClient (http, refresh token, multipart), ApiConstants, ApiResponse
  data/local/              SessionStorage (get_storage)
  services/                satu file per domain: auth_, registration_, user_, simpanan_, master_, loan_,
                           pembiayaan_service + session_service (profil di memori dan pilihan "sembunyikan saldo", dipakai bersama)
  modules/<fitur>/         bindings/ controllers/ views/ (+ widgets/) models/ dto/ utils/
  routes/                  app_pages.dart (app_routes.dart adalah `part`-nya)
```

- Arah dependensi: UI (`modules`) → `services` → `data`. `core` boleh dipakai semua, tetapi **tidak boleh mengimpor `modules`**.
- Tidak ada lapisan domain, use case, atau repository. Itu keputusan sadar (hanya belasan endpoint, logika tipis); jangan menambahnya tanpa bertanya.
- Modul dijaga sedikit: seluruh registrasi di `modules/register/`, lupa password di `modules/forgot_password/`. Tab Simpan di `modules/simpanan/`, tab Transaksi di `modules/transaksi/`; tab Pinjam dan detailnya ada di `modules/loan/`; layar PIN transaksi di `modules/pin_entry/`. Jangan membuat modul atau folder baru tanpa bertanya.

## Konvensi kode

1. **Service dan DI.** Controller menerima service lewat constructor, dirangkai di `bindings/` dengan `getIt.get<XService>()`. Satu service → field `service`; dua service → nama per tipe (`registration`, `master`, ...). **Service baru wajib didaftarkan di `config/app_config.dart`**; kalau lupa, errornya baru muncul saat runtime (`test/di_registration_test.dart` menangkapnya).
2. **Endpoint dan DTO.** Method endpoint ditaruh di service sesuai domain. Method dengan **lebih dari 2 parameter** menerima DTO (`modules/<modul>/dto/XxxDto`, satu file per DTO, membentuk body lewat `toJson()` atau `toFields()` + `files`).
3. **Model.** Field yang bisa tidak dikirim API → nullable, dibaca dengan `core/utils/json_utils.dart` (`asString`, `asBool`, ...), bukan `as String`. Di UI tampilkan `AppUtils.orDash(...)`. Model respons di `modules/<modul>/models/`.
4. **Error.** Semua kegagalan API/jaringan dilempar sebagai `ApiException` (`core/errors/`), pesannya sudah berbahasa Indonesia. Galat validasi per field ada di `fieldErrors` → tampilkan lewat `errorText` pada `CustomTextField`.
5. **Loading.** Shimmer (`core/components/app_shimmer.dart`) untuk memuat data; `AppUtils.runWithLoading` (overlay) untuk aksi simpan/kirim. Navigasi dilakukan setelah overlay tertutup.
6. **Notifikasi.** Hanya lewat `AppUtils.showSuccess` (gaya bawaan, hitam, **jangan hijau**), `showError` (merah), `showWarning` (oranye). Jangan memakai `Get.snackbar` atau memanggil `Fluttertoast` langsung. Android 12+ memotong toast bawaan di 2 baris, jadi pesan sukses dibuat singkat.
7. **UI.** Pakai ulang `core/components/*`, `AppColors`, `AppTextStyles`. Konstanta bersama di `core/constants/`. Warna teks dan garis input dijaga kontrasnya oleh `test/ui_foundation_test.dart`; teks minimal 12px (kecuali gambar kartu anggota dan layar notifikasi).
   - **Aksi ber-PIN:** form → `ConfirmSheet` (angka utama + ringkasan, tombol "Lanjutkan", tanpa kolom PIN) → layar PIN `modules/pin_entry/` lewat `PinEntryController.open(PinRequest(description:, submit: (pin) => ...))` → hasil. Layar PIN memakai keypad sendiri dan mengirim otomatis di digit ke-6. PIN salah/belum diatur tampil di layar PIN (dengan tombol "Atur PIN"); galat lain → toast dan layar ditutup dengan hasil `null`. Controller alur menyediakan `review()` (buka lembar), `confirm()` (buka layar PIN, lalu navigasi), dan `submitWithPin(pin)` (bangun DTO + kirim). Di tes, pakai `test/helpers/pin_keypad.dart` (`pinEntryPage()`, `enterPin`).
   - **Lampiran foto:** `PhotoAttachments` + `PhotoAttachmentMixin` (maks. 5, 10 MB, field `dokumen`). Kotak putus-putus "Tambah foto" membuka pilihan galeri/kamera dan sudah memuat keterangan batas, jadi jangan menambah teks batas lagi di layar.
   - **Nominal rupiah:** `AmountField` (angka besar bergaris bawah, awalan "Rp", badge nominal cepat). Pilihan terpilih (kartu pilihan, badge) memakai marun penuh dengan teks putih, bukan latar transparan/krem.
   - **Pilihan tunggal (pengganti dropdown):** `ChoiceCard` (ikon, judul, keterangan singkat, tanda pilih). Jangan memasukkan angka seperti saldo ke keterangannya (tulisan kecil); tampilkan besar di luar kartu. `AmountField` punya `maxPreset` (badge "Semua" = nilai batas) dan `helperText` (mis. "Maksimal Rp …", digantikan galat bila ada). Form Tarik Dana memakainya: aturan bulan penarikan simpanan terpilih (`SumberTarik.aturan(bulan)`) tampil sebelum nominal diisi, hijau bila bulan ini boleh dan oranye bila belum (tombol Lanjutkan nonaktif).
   - **Daftar bertahap:** turunkan `PagedListController`. **Proses pengajuan:** `ProcessTracker`; jangan menampilkan tanggal atau langkah yang tidak dikirim server.
   - **Aksi sulit dibatalkan** (hentikan setoran, batalkan pengajuan): tombol kecil di kartu "Kelola" di akhir isi halaman (bukan bilah bawah, bukan tombol selebar layar) → `SlideConfirmSheet` (akibat dijelaskan, tombol aman besar, lalu `SlideToConfirm`: harus digeser penuh, ketukan tidak cukup; pembaca layar mengaktifkannya lewat ketuk semantik). Warna marun saja, bukan merah. `ConfirmDialog` hanya untuk konfirmasi ringan.
   - **Detail pinjaman dan kredit barang:** hero marun (`LoanHero`) lalu `LoanDetailTabs` (segmen "Ringkasan" | "Jadwal"; awal di Ringkasan, pilihan tab hanya state tampilan). Tab Jadwal (`InstallmentSchedule`) berupa satu kartu berisi baris datar per angsuran (penanda lunas/terlambat/berikutnya, nominal), diketuk untuk melihat pokok dan bunga; jangan kembali ke satu kartu besar per angsuran.
   - Lainnya: `EmptyState`, `ConfirmDialog` (tombol berupa kata kerja), `SegmentedSwitch`, `SheetCloseButton`.
   - **Latar marun berornamen:** `MaroonPattern` + `MaroonPatternPainter` (gradasi, pita bergaris miring, pesawat kertas, segitiga krem, "///", titik; posisi ornamen diatur pemakai). Dipakai header Home, kartu total di rincian saldo, dan tab Simpan serta Pinjam lewat `MaroonTabHeader` (tanpa lengkung; judul + isi opsional; kartu putih `ActionCard` menjorok ke bawah `MaroonTabHeader.overlap` px dengan `Transform.translate` pada isi di bawah header; tinggi minimal 192, tab Pinjam 150). Tab Transaksi masih memakai `TabPageHeader`.
8. **Bahasa.** Teks UI, pesan error, dan komentar memakai **Bahasa Indonesia**. Nama field API (snake_case) dipetakan ke camelCase di Dart.
9. **Keamanan.** Jangan me-log atau menyimpan password, PIN, atau token. `registration_token` hanya di memori (lewat `RegistrationData` dan `Get.arguments`).

## Perintah

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api/v1   # emulator Android; tanpa flag: http://localhost:5000/api/v1
flutter analyze
flutter test
flutter test --coverage                                                # menulis coverage/lcov.info (sudah di .gitignore)
dart tool/coverage_summary.dart                                    # ringkasan coverage per lapisan
dart tool/coverage_summary.dart --file=<teks>                      # baris yang belum terliput, untuk file yang path-nya memuat <teks>
flutter build apk --debug
(cd ../API-KOPERASI && npm start)                                      # backend, port 5000
```

Preview web ada di `.claude/launch.json` (`flutter-web`, port 8080), tetapi toast belum aktif di web.

## Pengujian

**Wajib: setiap perubahan perilaku disertai unit test di `test/`, dalam perubahan yang sama.** Berlaku untuk fitur baru, perbaikan bug, dan refaktor yang menyentuh logika. Jangan menunda tes ke "nanti".

- **Bug:** tulis tes yang mereproduksi bug dan **gagal** dulu, baru perbaiki sampai lulus.
- **Fitur atau perubahan:** uji jalur sukses, jalur gagal, dan kasus batas (null, kosong, tipe aneh, respons 400/401/403/404/500, timeout dan tanpa koneksi, input tepat di batas validasi).
- **Tes baru harus benar-benar menangkap masalah.** Rusak kodenya sementara (atau balikkan perbaikan), pastikan tesnya gagal, lalu kembalikan.
- **Jangan melemahkan tes agar lulus.** Ubah atau hapus tes yang ada hanya bila perilakunya memang berubah, dan sebutkan itu di laporan.
- UI statis tanpa logika boleh tanpa tes, tetapi sebutkan alasannya di laporan.
- Menyentuh controller atau service yang belum punya tes → tambahkan tes untuk perilaku yang kamu ubah (tidak perlu menutup seluruh kelasnya).

Apa yang diuji di tiap lapisan, dengan contoh untuk ditiru:

| Lapisan | Yang diuji | Contoh |
|---|---|---|
| Model | `fromJson` dengan data lengkap, kosong, dan tipe aneh (tidak boleh crash) | `test/register_api_test.dart` |
| DTO | bentuk body (`toJson`, `toFields`) dan field opsional | `test/dto_test.dart` |
| Service | path, method, body, header `Authorization`, parsing respons, pemetaan error ke `ApiException`; pakai `MockClient` (tanpa jaringan), lewat `buildApi(storage, handler)` | `test/register_api_test.dart`, `test/auth_service_test.dart` |
| Controller | validasi (input salah → **tidak ada request**), state, navigasi beserta argumen, galat server | `test/register_flow_test.dart` |
| Util | fungsi murni (`AppUtils`, `json_utils`, toast) | `test/toast_test.dart`, `test/profile_data_test.dart` |
| Widget | hanya perilaku bermakna: tidak overflow di layar sempit, galat per field tampil, shimmer → data | `test/home_view_test.dart`, grup `CreatePasswordView` di `test/register_flow_test.dart` |
| DI | service baru terdaftar | `test/di_registration_test.dart` (tambahkan tipe baru ke daftar `registered()`) |

Aturan teknis:

- Nama tes berbahasa Indonesia dan deskriptif; satu perilaku per tes. Tes saling independen: bila butuh storage, buat baru di `setUp` (`newSessionStorage`); `tearDown` memanggil `Get.reset()`.
- Tanpa jaringan atau backend sungguhan, tanpa `sleep` atau waktu nyata (pakai `tester.pump(Duration)`), data uji fiktif.
- Helper di `test/helpers/`: `buildApi` (mengembalikan `TestApi` berisi semua service dari satu `MockClient`), `newSessionStorage`, `ToastRecorder` (merekam toast di batas plugin; panggil `settle(tester)` di akhir tes widget). Tanpa `ToastRecorder`, panggilan toast di tes ditelan diam-diam.
- Jangan membungkus aksi yang memicu timer di `tester.runAsync`: timernya lepas dari kendali tes dan bocor ke tes lain. Untuk aksi yang butuh async nyata (encode PNG tanda tangan), lihat `submitWithRealAsync` di `test/register_flow_test.dart`.
- Font di tes adalah Ahem (teks lebih lebar dari aslinya), jadi tes layout bersifat konservatif. `google_fonts` mencetak galat jaringan di tes; itu normal.
- Menjalankan: `flutter test` (semua), `flutter test test/dto_test.dart` (satu file), `flutter test --plain-name "teks nama tes"` (satu tes).
- **Coverage:** setelah `flutter test --coverage`, pakai `dart tool/coverage_summary.dart --file=<nama file>` untuk melihat nomor baris yang belum terliput pada file yang kamu ubah, lalu tulis tes untuk cabang yang penting. Tidak ada ambang wajib; jangan menulis tes asal-asalan demi angka. File yang tidak pernah di-import oleh tes tidak dihitung Flutter (skrip mendaftarnya terpisah). Skripnya Dart murni di `tool/` (tanpa `lcov`), dites oleh `test/coverage_summary_test.dart`.
- Selesai bila `flutter analyze` bersih, tes untuk perubahan itu ada dan lulus, dan `flutter test` tidak menambah kegagalan. **`test/widget_test.dart` (template counter bawaan) gagal sejak awal; itu diketahui dan bukan akibat perubahan baru.**

## Backend dan Postman

- Baca source `../API-KOPERASI` untuk memastikan validasi dan kode error: `src/modules/auth/{route,validator,service}.js` dan `src/docs/openapi.yaml`. Contoh respons di Postman pernah menyimpang dari backend.
- Collection Postman bernama "API KOPERASI" (workspace "My Workspace"). Hanya request *Verify OTP* yang sudah punya test; Step 1, 3–6, dan request `[NEG]` belum, dan skrip rancangannya tidak tersimpan di repo.
- Perilaku server yang penting:
  - PIN transaksi salah dijawab **401**. `ApiClient` tidak me-refresh/mengulang bila pesan 401 memuat "PIN"; jaga pesan galat token tetap tanpa kata itu.
  - Berkas di `storage/` hanya terbuka lewat URL bertanda tangan (`foto_profil_url`, berlaku 10 menit). Host-nya dari `APP_URL` backend; `ApiConstants.assetUrl` mengganti host loopback dengan host API.
  - `/simpanan/saldo` tidak mengirim UUID jenis; penarikan mencocokkannya lewat nama + kategori (`modules/simpanan/utils/sumber_tarik.dart`).
  - Biaya admin tarik (Rp20.000) konstanta server yang tidak dikirim API (`AppConstants.biayaAdminTarik`).
  - **Jangan** mengirim `pin` lewat `PATCH /users/me` (server menimpanya tanpa PIN lama), maupun `biaya_administrasi`/`adm_pickup`/`persen_margin` pada pembiayaan.
  - Dokumen frontend di backend tidak selalu sama dengan source (bentuk saldo, field lampiran `dokumen`).
  - Registrasi bertahap (OTP → password → profil → KYC → selesai) dengan `registration_token` berlaku 24 jam; salah urutan → 403.
  - Setelah OTP terverifikasi, email/NIPY yang sama **tidak bisa mendaftar ulang** sampai draft kedaluwarsa. Saat uji manual pakai email dan NIPY baru.
  - OTP berlaku 5 menit, maksimal 5 kali salah; kirim ulang maksimal 3 kali dengan jeda 60 detik.
  - Rate limit endpoint auth: 100 request / 15 menit.

## Keputusan dan jebakan

- **Bukan repo git**: tidak ada riwayat perubahan. Buat cadangan sebelum refaktor besar dan hati-hati menimpa file.
- Jangan menjalankan `dart format` ke seluruh proyek: puluhan file lama belum terformat. Format hanya file yang kamu ubah atau buat.
- fluttertoast dipatok `^9.0.0` karena SDK; naikkan ke `^10.0.2` setelah Flutter ≥ 3.44. Toast di web sengaja belum aktif (butuh `toastify-js` dari CDN di `web/index.html`).
- UI masih mengimpor `ApiFile` dan `ApiConstants.assetUrl` dari `data/` (kebocoran kecil yang diketahui).
- Registrasi: password minimal 6 karakter dan skor kekuatan ≥ 3; PIN wajib tepat 6 digit (di server opsional).

## Cara bekerja dengan pengguna

- Pengguna berbahasa Indonesia; jawab dalam Bahasa Indonesia.
- Untuk perubahan besar atau refaktor: buat plan dulu, minta review, baru kerjakan.
- Tanyakan dulu sebelum menambah paket, modul, atau folder baru.
- Tulis unit test untuk setiap perubahan perilaku (lihat bagian Pengujian). Verifikasi dengan `flutter analyze` dan `flutter test`, lalu laporkan jujur apa yang **belum** diverifikasi (mis. belum dijalankan di emulator atau perangkat).

## Tertunda (per 2026-11-28)

- Pelunasan dipercepat: ditunda atas keputusan pengguna (pembayaran lewat potong gaji; API baru menerima Transfer/Tunai).
- Notifikasi dan daftar departemen belum punya sumber data. Ubah password saat login dan lupa PIN belum punya endpoint.
- Alur baru (PIN, tarik, setoran, kredit barang, unduh kartu, foto bertanda tangan) belum diuji dengan backend dan perangkat sungguhan.
- Nama bulan di kalender tanggal lahir masih bahasa Inggris (butuh `flutter_localizations`).
- Permintaan untuk backend dicatat di `docs/rencana-implementasi-api.md`.
- Sisa pekerjaan Postman (lihat atas) dan menaikkan fluttertoast ke 10.x.
- Celah tes yang diketahui: `LoginController` dan `OnboardingController` (login dan pemulihan sesi) belum punya tes controller; `OtpTimerMixin` dan `PageMeta` hanya terliput tidak langsung. Tambahkan saat menyentuhnya. Stub notifikasi menunggu implementasinya.

## Memelihara file ini

Perbarui saat arsitektur atau konvensi berubah. Jangan menaruh angka sementara (mis. jumlah test) atau status fitur rinci di sini; itu tempatnya `docs/rencana-implementasi-api.md`.
