# Rencana Implementasi API — Koperasi (Flutter)

Sumber: Postman Collection **API KOPERASI** (`base_url` = `http://localhost:5000/api/v1`) dan view yang **sudah ada** di `lib/app/modules`.
Endpoint admin, pinjaman, pembiayaan, payroll, dan simpanan lanjutan **tidak** dimasukkan, karena belum ada view-nya (lihat bagian "Di luar scope").

---

## 1. Ringkasan temuan

| # | Temuan | Dampak |
|---|--------|--------|
| 1 | ~~Urutan registrasi di app tidak cocok dengan API~~ **Terselesaikan:** backend kini memakai alur 6 langkah bertahap (data awal → OTP → password → profil → rekening/KYC → persetujuan) dengan `registration_token`, sama dengan urutan layar di app. `POST /auth/register` lama (dengan password) tetap ada di Postman sebagai "Register - Old" dan tidak dipakai app. | Dikerjakan di Fase 5. |
| 2 | **Tidak ada endpoint reset/ubah password.** Hanya `send-otp` dan `verify-otp`. | Alur Lupa Password (4 view) hanya bisa jadi 2/3 — layar *Password Baru* terblokir sampai backend menambah endpoint. |
| 3 | `verify-otp` pada alur registrasi mengembalikan `registration_token` (bukan token login). | Token dibawa di memori ke langkah 3–6; akun baru berstatus "Menunggu Verifikasi" dan tidak otomatis login. |
| 4 | Field di view yang **tidak ada** di API: unit, pemilik rekening, jumlah notifikasi, daftar departemen. (NIK, tanda tangan PNG, dan persetujuan S&K kini ada di alur registrasi.) | Lihat bagian 6. |
| 5 | `PATCH /users/me` tidak menerima `email`. | Field email di Edit Data Pribadi dibuat read-only. |
| 6 | Path gambar dari API relatif (`/public/banners/...`, `storage/kyc/...`). | Perlu helper `ApiConstants.assetUrl(path)` (host tanpa `/api/v1`). |
| 7 | Kode awal: `ApiConstants.baseUrl = 'API_BASE_URL'` (placeholder), `signUp = '/auth/signup'` (di API: `/auth/register`), belum ada refresh token, `AppConfig.injectDependency()` dipanggil **setelah** `runApp`. | Sudah dibereskan di Fase 0 (sekaligus ganti Dio → `http`). |

Format respons seragam:
```json
{ "success": true, "statusCode": 200, "message": "...", "data": {...}, "meta": {page,limit,total_data,total_page} }
{ "success": false, "statusCode": 400, "error": { "code": "VALIDATION_ERROR", "message": "...", "details": [{"field":"nama_lengkap","message":"..."}] } }
```
Catatan: pagination `meta` tidak konsisten antar endpoint (`total/totalPages` di banner, `total_data/total_page` di pengajuan) — parse keduanya.

---

## 2. Pemetaan View → Endpoint

| View (route) | Controller | Endpoint | Status |
|---|---|---|---|
| Onboarding `/onboarding` | `OnboardingController` | — (cek sesi tersimpan → auto-login ke home) | ✅ siap |
| Login `/login` | `LoginController.login()` | `POST /auth/login` `{identifier, password}` | ✅ siap |
| Register (langkah 1) `/register` | `RegisterController.sendOtp()` | `POST /auth/register` `{nipy, nama_lengkap, email}` → OTP dikirim ke email | ✅ siap |
| OTP (langkah 2) `/otp` | `OtpController.next()/resend()` | `POST /auth/verify-otp` `{email, otp}` → `registration_token`; `POST /auth/send-otp` `{email}` (maks. 3 kali, jeda 60 dtk) | ✅ siap |
| Buat Password (langkah 3) `/create-password` | `CreatePasswordController.next()` | `POST /auth/register/password` `{registration_token, password}` | ✅ siap |
| Lengkapi Profil (langkah 4) `/complete-profile` | `CompleteProfileController.next()` | `POST /auth/register/profile` (nik 16 digit, jenis_kelamin, departemen, alamat) | ✅ siap (daftar departemen masih hardcode) |
| Rekening Bank (langkah 5) `/bank-account` | `BankAccountController` | `GET /master-bank` (publik), `POST /auth/register/kyc` (multipart: bank_uuid, no_rekening, foto_ktp, foto_selfie) | ✅ siap |
| Syarat & Ketentuan (langkah 6) `/terms-agreement` | `TermsAgreementController` | `GET /terms-conditions/active` (publik), `POST /auth/register/complete` (multipart: agree_terms, terms_uuid, tanda_tangan PNG) | ✅ siap |
| Lupa Password `/forgot-password` | `ForgotPasswordController.verifyEmail()` | `POST /auth/send-otp` `{email}` | ⚠️ semantik OTP perlu konfirmasi |
| OTP Reset `/reset-otp` | `ResetOtpController` | `POST /auth/verify-otp`, `POST /auth/send-otp` | ⚠️ idem |
| Password Baru `/new-password` | `NewPasswordController.save()` | **tidak ada endpoint** | ❌ terblokir backend |
| Home `/home` | `HomeController` | `GET /users/me`, `GET /simpanan/saldo`, `GET /simpanan/riwayat?limit=5`, `GET /banners` | ✅ (notifikasi ❌) |
| Profil `/profile` | `ProfileController` | `GET /users/me`, `PATCH /users/me` (foto_profil), `POST /auth/logout` | ✅ siap |
| Data Pribadi `/personal-detail` | `PersonalDetailController` | `GET /users/me` | ✅ (unit & pemilik rekening ❌) |
| Edit Data Pribadi `/edit-personal` | `EditPersonalController.save()` | `PATCH /users/me` (nama_lengkap, no_handphone, alamat, departemen) | ✅ (email read-only) |
| Kartu Anggota `/member-card` | `MemberCardController` | `GET /users/kartu-anggota` | ✅ (unduh PDF dibuat di sisi app) |

Pemetaan field respons → UI:

- **`/users/me`** → `uuid, nipy, nama_lengkap, email, alamat, departemen, no_handphone, no_rekening, nama_bank, status_keanggotaan, foto_profil/ktp/selfie, role{uuid,name}`; setelah update juga `tempat_lahir, tanggal_lahir, jenis_kelamin, agama, kode_pos, jabatan`.
  - Home/Profil: `userName`=nama_lengkap, `memberRole`=role.name, `memberNumber`=nipy, `isVerified`=`status_keanggotaan == 'Aktif'`.
  - Data Pribadi: `position`=jabatan, `accountNumber`=no_rekening, `bankName`=nama_bank.
- **`/users/kartu-anggota`** → `nomor_anggota, nama_lengkap, departemen, tanggal_bergabung ("yyyy-MM-dd HH:mm:ss"), status_keanggotaan, foto_profil, qr_code_data (base64 JSON), koperasi_info{nama, legalitas}` → `cooperativeName`=koperasi_info.nama, `joinDate`=format `dd MMM yyyy`.
- **`/simpanan/riwayat`** → `jenis_simpanan (Pokok|Wajib|Sukarela), nama_simpanan, jenis_transaksi (Setor|Tarik), nominal, metode_pembayaran, status, created_at` → `HomeTransaction` (title=nama_simpanan, `Setor`=income, `Tarik`=expense).
- **`/simpanan/saldo`** → `data[]` per jenis simpanan + `meta.total_saldo`. Contoh di Postman berisi `data: []`, **bentuk item belum terdokumentasi** → konfirmasi lewat 1 panggilan nyata sebelum membuat model.
- **`/banners`** → `uuid, title, image_url (relatif), position, is_active` → carousel (urutkan by `position`, filter `is_active`).
- **`/master-bank`** → `uuid, nama_bank, is_active` (paginated, `limit` default 10; view butuh semua → pakai `limit=100` atau loop halaman).
- **`/terms-conditions/active`** → `title, content` (teks panjang bernomor); **404 jika belum ada yang aktif** → tampilkan fallback teks statis yang sudah ada di controller.

---

## 3. Fase implementasi

Urutan dipilih agar tiap fase bisa dites end-to-end dan tidak bergantung pada keputusan backend sedini mungkin.

### Fase 0 — Fondasi jaringan (≈ 1–2 hari)
Tidak mengubah tampilan.

> **Keputusan: memakai paket `http`, Dio dihapus.** Alasan memilih `http` adalah kebiasaan tim. Konsekuensinya refresh token, retry, timeout, dan multipart ditulis di satu kelas `ApiClient`, bukan interceptor. Tidak ada progress upload bawaan (cukup spinner).

**Status: langkah 1–4 dan sebagian 6 sudah dikerjakan** (Dio sudah dihapus dari `pubspec.yaml` dan kode; `flutter analyze` tanpa error baru).

1. ✅ **Konfigurasi** — `ApiConstants`: `baseUrl` dari `--dart-define=API_BASE_URL=...` (default `http://localhost:5000/api/v1`; Android emulator pakai `http://10.0.2.2:5000/api/v1`), semua path endpoint untuk view yang ada, `assetUrl(path)`. `signUp` diganti `register`.
2. ✅ **Envelope & error** — `ApiResponse` di `lib/app/data/network/` (di samping `api_client.dart`), `ApiException` di `lib/app/core/errors/` (dipakai UI dan util, jadi milik core):
   - `ApiResponse` (message, data, meta mentah) dan `PageMeta` (mengerti dua format paginasi backend).
   - `ApiException {code, message, statusCode, fieldErrors}` — dibuat dari body error API, serta timeout / tanpa koneksi → pesan Indonesia.
3. ✅ **Penyimpanan sesi** — `SessionStorage` (`lib/app/data/local/`) memakai **`get_storage`** (bukan `shared_preferences`): `token`, `refreshToken`, `user`, flag `remember`. `GetStorage.init()` dipanggil di `main()`. Pembacaan sinkron. Catatan: tidak terenkripsi; bila perlu, token bisa dipindah ke `flutter_secure_storage` dengan mengubah satu kelas ini.
4. ✅ **`ApiClient` berbasis `http`** (`lib/app/data/network/api_client.dart`) — `get/post/put/patch/delete` + `multipart/patchMultipart` (`ApiFile` dengan content-type jpg/png/pdf, memakai `http_parser`). Token `Bearer` otomatis untuk `auth: true`. Saat 401 → `POST /auth/refresh-token {refreshToken}`, simpan token baru, ulangi request **sekali** (request dibangun ulang, aman untuk multipart); satu refresh pada satu waktu meski banyak 401 paralel; jika ditolak server → sesi dihapus dan `onSessionExpired` → `Get.offAllNamed(AppRoutes.login)`. Gagal jaringan saat refresh tidak menghapus sesi. Log hanya method, URL, status (tanpa header/body, jadi password tidak bocor) dan hanya di debug.
5. ✅ **Struktur layer (mengikuti struktur proyek)** — controller menerima service lewat binding (`getIt.get<XService>()`), dan pemanggilan endpoint ditulis sebagai method di `lib/app/services/`, **satu file per domain**: `auth_service` (login, sesi, logout), `registration_service` (registrasi 6 langkah), `user_service` (profil, kartu anggota), `simpanan_service` (saldo, riwayat), `master_service` (banner, bank, S&K; semuanya publik). Awalnya satu `ApiService`; dipecah karena sudah 389 baris. Controller dengan satu service memakai field `service`; yang butuh dua memakai nama per tipe (mis. `registration` dan `master`). `SessionService` (profil di memori) memakai `UserService` dan `SessionStorage`. Model diletakkan di `modules/<modul>/models/` (seperti `register/models/registration_data.dart`), mis. `modules/login/models/auth_user.dart`. Helper khusus satu modul ditaruh di `modules/<modul>/utils/` (mis. `register/utils/registration_guard.dart`). Method service dengan lebih dari dua parameter menerima **DTO** (`modules/<modul>/dto/`, satu file per DTO, membentuk body request sendiri lewat `toJson()` atau `toFields()` + `files`): `LoginDto`, `RegisterDto`, `RegisterPasswordDto`, `RegisterProfileDto`, `RegisterKycDto`, `RegisterCompleteDto`.
   Konstanta bersama di `core/constants/` (mis. `AppConstants.allowedRoles`), komponen UI bersama di `core/components/`.
6. **Perbaikan kecil** — ✅ `AppConfig.injectDependency()` sudah dipindah **sebelum** `runApp` dan `fetchUsers` contoh dihapus; ⏳ tambah dependensi `intl` (format tanggal/rupiah; `HomeController.formatRupiah` bisa diganti).
7. **Helper UI** — `AppUtils.runWithLoading(...)` + `showError(ApiException)` (toast merah via `fluttertoast`) agar semua controller konsisten (✅ lihat bagian "Loading aksi simpan/kirim").

**Selesai bila:** `flutter analyze` bersih; panggilan `GET /master-bank` dari tombol sementara berhasil membawa header Bearer; 401 palsu memicu refresh.

### Fase 1 — Login, sesi, logout (≈ 1 hari) — ✅ kode selesai
Dikerjakan: `AuthUser` (`modules/login/models/`), method `login/restoreSession/logout` di `AuthService`, `LoginController`, `OnboardingController` (cek sesi; placeholder shimmer menggantikan tombol "Masuk" selama pengecekan), `ProfileController.logout()`, toast "Sesi berakhir" saat refresh token gagal, dan `AppUtils.showSuccess/showError/showWarning`. Keputusan sementara: role selain `Anggota` ditolak (daftar di `AppConstants.allowedRoles`, `core/constants/app_constants.dart`); anggota dengan status selain "Aktif" tetap boleh masuk (menunggu keputusan pertanyaan #6). Login dicoba di UI hanya lewat tes otomatis (16 tes lulus) dan probe `curl` ke backend lokal dengan kredensial palsu; **belum dicoba manual di emulator dengan akun asli**.

- `LoginController.login()`: validasi input → `POST /auth/login` → simpan `token`, `refreshToken`, `user` → `Get.offAllNamed(AppRoutes.home)`. `rememberMe == false` → simpan hanya di memori (hapus saat app ditutup).
- `OnboardingController.onInit()`: jika ada sesi tersimpan → validasi dengan `GET /auth/me` → langsung ke home; 401 → ke login.
- `ProfileController.logout()`: `POST /auth/logout {refreshToken}`; **apa pun hasilnya** hapus sesi lokal lalu `offAllNamed(login)`.
- Error: 401 "kredensial salah" ditampilkan di bawah field; `status_keanggotaan != 'Aktif'` → pesan "akun belum diverifikasi".
- Role selain `Anggota` (Admin/Bendahara, dll.): app ini hanya punya layar anggota → **tolak login dengan pesan jelas** (lihat pertanyaan terbuka).

### Fase 2 — Baca profil & kartu anggota (≈ 1–1.5 hari) — ✅ kode selesai
Redesain tampilan kartu (marun polos, tulisan krem, watermark logo Koperasi Indonesia di tengah dari `assets/images/logo_koperasi_indonesia.webp` diwarnai krem lewat `ColorFilter`, nama serif besar, QR di tile krem): widget `MemberCardFace` (`modules/member_card/views/widgets/`). Dikerjakan: `UserProfile` (`modules/profile/models/`), `MemberCard` (`modules/member_card/models/`), `UserService.getMe()/getKartuAnggota()`, `SessionService` (`services/session_service.dart`, didaftarkan di getIt; dibersihkan saat login, logout, dan sesi berakhir; stale-while-revalidate; satu request untuk panggilan bersamaan), komponen `ErrorRetryView` dan `NetworkAvatar`, formatter `AppUtils.formatDate/orDash`. View Profil / Data Pribadi / Kartu Anggota memakai shimmer + "Coba Lagi"; kartu anggota menampilkan QR asli (`qr_flutter`). Baris "Unit Kerja" dihapus (tidak ada di API); "Atas Nama" = nama anggota. 13 tes baru (model, SessionService, view). **Belum:** unduh kartu PDF, ganti foto (Fase 4), pengecekan apakah `storage/...` butuh token (`NetworkAvatar` sudah mengirim Bearer hanya ke host API), dan uji manual di emulator dengan akun asli.

- Model `UserProfile` (+ `Role`), `MemberCard` — `fromJson` defensif (banyak field nullable).
- `UserService.getMe()`, `getKartuAnggota()`.
- Ubah `ProfileController`, `PersonalDetailController`, `MemberCardController`: field `final` hardcode → `Rx`/`Rxn` + `isLoading`/`error`, panggil di `onInit`, view dibungkus `Obx` (**shimmer** — `ShimmerLines`/`ShimmerCard`, lihat bagian Loading + tombol "Coba lagi").
- Berbagi data: simpan `UserProfile` di `SessionController` (permanen via `Get.put(permanent: true)`) supaya Home, Profil, Data Pribadi tidak fetch berulang; refresh setelah edit.
- Foto profil: `Image.network(assetUrl(foto_profil))` dengan header Authorization jika path `storage/...` ternyata dilindungi (cek 1 request nyata).
- Kartu anggota: render `qr_code_data` dengan `qr_flutter`; **Unduh Kartu** → generate PDF di app (`pdf` + `printing`/`share_plus`) karena API tidak punya endpoint PDF. Boleh ditunda ke Fase 4.

### Fase 3 — Home (≈ 1 hari) — ✅ kode selesai (banner, header, saldo, transaksi)
**Banner (selesai):** `HomeBanner {uuid?, title?, imageUrl?, position?, isActive?, createdAt?, updatedAt?}` (`modules/home/models/`), `MasterService.getBanners()` (`GET /banners`, publik tanpa token, semua halaman, hanya yang aktif & punya gambar, urut `position`), `HomeController` memuat saat Home dibuka. Widget `HomeBannerCarousel` (`views/widgets/`): shimmer saat memuat; `PageView` gambar (`Image.network`, shimmer saat gambar dimuat, ikon bila gambar gagal) dengan judul di atas gradasi tipis; indikator titik sesuai jumlah banner (hanya bila > 1); auto-play tiap 5 detik yang dihitung ulang saat digeser manual; **disembunyikan** bila kosong atau gagal. Banner statis desain lama ("Bersama Tumbuh Lebih Baik") dilepas dari Home (file asetnya masih ada di `assets/`). 10 tes. Catatan: API belum punya field tautan/aksi, jadi banner belum bisa diketuk.

- `SimpananService.getSaldo()`, `getRiwayat(page, limit)`, `MasterService.getBanners()`. Loading: `ShimmerCard` untuk kartu saldo & banner, `ShimmerList` untuk "Transaksi Terakhir".
- `HomeController`: ganti data dummy; panggil paralel (`Future.wait`) + pull-to-refresh. `principalBalance` = saldo jenis **Pokok** (filter dari `data[]`, setelah bentuk item dikonfirmasi) atau `meta.total_saldo` jika yang dimaksud total.
- Daftar "Transaksi Terakhir" hanya memuat transaksi **simpanan** (Setor/Tarik). Item "Angsuran Pinjaman" di mockup butuh endpoint pinjaman → ditunda sampai view pinjaman ada.
- Banner: sumber dari API; jika kosong, sembunyikan carousel.
- `notificationCount`: tidak ada endpoint → sembunyikan badge sampai ada.
- Tombol "Lihat Semua" & item menu `Simpan/Pinjam/Transaksi` di bottom nav belum punya view (`route == null`) → tetap nonaktif.

#### Fase 3 lanjutan — ✅ dikerjakan: header, saldo, transaksi terakhir

**Bentuk data (dari Postman; menjawab pertanyaan #9):**
- `GET /simpanan/saldo` → `data[] {uuid, jenis_simpanan: "Pokok"|"Wajib"|"Sukarela" (nama kategori, string), saldo, created_at, updated_at}`, `meta {total_saldo, jumlah_jenis}`. Satu baris per kategori yang punya saldo (contoh kosong: `data: []`).
- `GET /simpanan/riwayat` → `data[] {uuid, jenis_simpanan, nama_simpanan, jenis_transaksi: "Setor"|"Tarik", nominal, metode_pembayaran, status ("Berhasil", nilai lain belum terdokumentasi), created_at}`, `meta {total,page,limit,totalPages}`.
- Header memakai profil dari `SessionService` (`GET /users/me`), tanpa endpoint baru.
- Tidak ada endpoint notifikasi, dan tidak ada endpoint pembayaran angsuran (`/pinjaman/riwayat` adalah riwayat *pengajuan*, bukan angsuran).

**Langkah:**
1. Model (nullable-safe, `modules/home/models/`): `SaldoSimpanan`, `SaldoSummary {items, totalSaldo?, jumlahJenis?}`, `TransaksiSimpanan` (`isIncome` = `Setor`). Nominal dibaca dengan `asDouble` (aman untuk `"300000.00"`).
2. `SimpananService.getSaldo()` dan `getRiwayatSimpanan({page, limit})` (+ meta paginasi untuk "Lihat Semua" nanti).
3. `AppUtils.formatRupiah` (pindah dari `HomeController`, mendukung `null` → "-").
4. `HomeController`: buang data contoh; state per bagian (`saldo`, `transaksi`, masing-masing `isLoading` + `error`); `refreshAll()` memakai `Future.wait`; satu bagian gagal tidak mengganggu yang lain.
5. `HomeView`: header dari profil (`NetworkAvatar` 60 px, nama, role, NIPY, centang verifikasi); kartu saldo; daftar transaksi; `RefreshIndicator` (tarik untuk muat ulang semuanya).
6. Loading: kartu saldo → shimmer pada nominal; transaksi → `ShimmerList(4)`; kosong → "Belum ada transaksi"; gagal → pesan + "Coba lagi" di dalam bagian itu saja.
7. Tes: model, `getSaldo` (kosong / ada Pokok / tanpa Pokok), `getRiwayatSimpanan`, controller (sukses/gagal/sebagian gagal), widget (shimmer → data, kosong, gagal → coba lagi, tarik-untuk-muat-ulang).

**Keputusan yang diambil:** kartu saldo menampilkan **`meta.total_saldo`** (label "Total saldo simpanan") dan bisa diketuk → bottom sheet **Rincian Simpanan** (kartu total marun dengan hitung-naik, bar komposisi bersegmen, tiga jenis Pokok/Wajib/Sukarela selalu tampil + jenis lain dari server, persen, tanggal pembaruan); transaksi hanya status `Berhasil` bertipe Setor/Tarik, urut terbaru, `limit=5` + `sortBy=created_at&sortOrder=desc` dengan **pengulangan otomatis tanpa parameter urutan bila server menolaknya (400 validasi)**; badge notifikasi dihapus (tidak ada API); header memakai data login tersimpan selagi profil dimuat; tarik-untuk-muat-ulang memuat ulang semua bagian. **Belum diverifikasi dengan akun asli:** apakah `sortBy=created_at` diterima backend dan nilai `status` selain `Berhasil`.

### Fase 4 — Edit profil & foto (≈ 1 hari) — ✅ kode selesai
Dikerjakan: `UserService.updateMe({fields, files})` (`PATCH /users/me` multipart, memakai `ApiClient.patchMultipart`) → `UserProfile` terbaru; `ImageUtils` bersama (`core/utils/image_utils.dart`: JPG/JPEG/PNG ≤ 1 MB, dipakai juga oleh `BankAccountController`); `CustomTextField.errorText`. **Ubah Data Diri:** nama & email tetap read-only (API tidak menerima email; nama dikunci desain); yang bisa diubah `no_handphone`, `alamat`, `departemen`; hanya field yang berubah dikirim, tanpa perubahan → langsung kembali; overlay "Menyimpan data..."; galat validasi server tampil di bawah kolom terkait dan hilang saat mengetik; sukses → profil di `SessionService` diperbarui (Profil/Data Pribadi/Home ikut berubah) + toast sukses. **Ganti foto profil:** ketuk kamera di Profil → galeri → validasi → overlay "Mengunggah foto..." → `foto_profil`. 10 tes. **Belum:** unduh Kartu Anggota (PDF); ambil foto dari kamera (hanya galeri); uji dengan akun asli (apakah backend menerima string kosong untuk mengosongkan alamat/departemen belum diketahui).

- `UserService.updateMe(Map fields, {files})` memakai `client.patchMultipart` (PATCH multipart); kirim hanya field yang berubah.
- `EditPersonalController`: isi awal dari `SessionController.profile`; `save()` → `PATCH /users/me` (nama_lengkap, no_handphone, alamat, departemen); email ditampilkan read-only. Map `error.details[].field` ke pesan di tiap `CustomTextField`.
- `ProfileController.changePhoto()`: `image_picker` → validasi (JPG/PNG ≤ 1 MB, logika sudah ada di `BankAccountController` → ekstrak ke util bersama) → `PATCH` dengan `foto_profil` → refresh `SessionController`.

### Fase 5 — Registrasi 6 langkah — ✅ kode selesai
> **Struktur modul:** seluruh layar alur registrasi (register, otp, create_password, complete_profile, bank_account, terms_agreement, password_success) berada dalam satu modul `lib/app/modules/register/`. Alur lupa password (`forgot_password`, `reset_otp`, `new_password`) berada dalam `lib/app/modules/forgot_password/`.

Alur backend (draft per tahap; `registration_token` berlaku 24 jam; semua endpoint publik; salah urutan atau token kedaluwarsa → 403):

```
1 Register (nama, email, NIPY)   → POST /auth/register            OTP dikirim ke email (draft tahap 1)
2 OTP                             → POST /auth/verify-otp          → registration_token (tahap 2)
                                    kirim ulang: POST /auth/send-otp (maks. 3 kali, jeda 60 dtk)
3 Buat password                   → POST /auth/register/password   (tahap 3)
4 Lengkapi profil                 → POST /auth/register/profile    (nik 16 digit, jenis_kelamin, departemen, alamat; tahap 4)
5 Rekening bank                   → GET /master-bank ; POST /auth/register/kyc        (multipart; tahap 5)
6 Syarat & ketentuan              → GET /terms-conditions/active ; POST /auth/register/complete (multipart)
                                    → akun dibuat, status "Menunggu Verifikasi"
```

Dikerjakan:
- `RegistrationService`: `startRegistration`, `resendRegistrationOtp`, `verifyRegistrationOtp`, `setRegistrationPassword`, `setRegistrationProfile`, `setRegistrationKyc`, `completeRegistration`; `ApiClient.postMultipart`; konstanta endpoint di `ApiConstants`.
- `RegistrationData` kini membawa `registrationToken` (+ `copyWith`, `hasToken`) lewat `Get.arguments`; token hanya di memori, tidak di-log atau disimpan. `RegisteredUser` untuk hasil langkah 6.
- Tiap controller: validasi di sisi app → `AppUtils.runWithLoading` (overlay) → navigasi dengan data yang sama. Galat validasi server tampil di bawah kolom (`fieldErrors`) untuk nama/email/NIPY, NIK/alamat, dan nomor rekening. Halaman langkah 3–6 yang dibuka tanpa token menolak aksi (`ensureRegistrationSession`).
- Password: minimal 6 karakter (aturan server) dan skor kekuatan ≥ `AppConstants.minPasswordScore` (3). Bar kekuatan tampil tepat di bawah kolom "Password Baru" (segmen mengisi lebar, label tidak meluap). PIN: kolom wajib di app, tepat 6 digit angka (`AppConstants.pinLength`), tersembunyi, dikirim sebagai `pin` (di server sebenarnya opsional).
- Langkah 5 mengirim `bank_uuid` (bukan nama bank) dan nama file asli foto; langkah 6 mengirim tanda tangan PNG dari `SignatureController` dan `terms_uuid` dari S&K aktif.
- Selesai → `Get.offAllNamed(login)` + toast "menunggu verifikasi admin". Layar khusus belum dibuat.
- 59 tes register lulus (`test/register_flow_test.dart` mencakup service, model, dan keenam controller termasuk navigasi dan argumen yang dibawa).

Perilaku backend yang perlu diketahui:
- **Sesi tidak bisa dilanjutkan:** setelah OTP terverifikasi, mendaftar ulang dengan email/NIPY yang sama ditolak "sudah terdaftar" sampai draft kedaluwarsa (24 jam). Saat uji manual, pakai email/NIPY baru tiap kali atau bersihkan draft di database.
- OTP berlaku 5 menit; 5 kali salah → harus mulai ulang; kirim ulang maksimal 3 kali dengan jeda 60 detik.
- Rate limit endpoint auth: 100 request / 15 menit.
- Server memeriksa isi file (JPG/PNG sungguhan); tanda tangan wajib PNG. Batas server 5 MB, app membatasi 1 MB.
- Di langkah 6, server memeriksa berkas lebih dulu daripada token.

**Belum dicoba:** alur penuh di emulator dengan email sungguhan (OTP). Daftar departemen masih hardcode (tidak ada master di API).

### Fase 6 — Lupa password ✅ selesai (backend menambah endpoint 2026-11-23)
Alur: `POST /auth/forgot-password {email}` → `POST /auth/forgot-password/verify {email, otp}` → `reset_token` (64 hex, sekali pakai, 10 menit) → `POST /auth/reset-password {reset_token, password, confirm_password}` → layar sukses. Methodnya di `AuthService` (`requestPasswordReset`, `verifyPasswordResetOtp`, `resetPassword(ResetPasswordDto)`); `reset_token` dibawa lewat `Get.arguments` (hanya memori).
Perilaku server: respons forgot-password selalu sukses dengan pesan yang sama (tidak membocorkan status email) dan diam-diam tidak mengirim ulang bila < 60 detik; OTP 5 menit, maksimal 5 kali salah; hanya akun berstatus Aktif.

*Catatan lama (sebelum endpoint ada):*
- Dapat dibangun sekarang: `ForgotPasswordController` → `POST /auth/send-otp`; `ResetOtpController` → `POST /auth/verify-otp` + resend.
- **Terblokir:** `NewPasswordController.save()` — butuh endpoint mis. `POST /auth/reset-password {email, otp, password}` dari backend. Sementara: bangun method di `AuthService` + controller dengan interface siap, tombol dibiarkan menampilkan "Belum tersedia".
- Perlu konfirmasi: `send-otp`/`verify-otp` saat ini bermakna **aktivasi akun** ("akun Anda kini aktif"); untuk reset password sebaiknya ada parameter `purpose` agar tidak mengaktifkan akun yang belum diverifikasi admin.

---

### Pinjaman — simulasi dan pengajuan — ✅ kode selesai
Dikerjakan: `LoanService` (`services/loan_service.dart`, terdaftar di `AppConfig`): `getProducts()` (`GET /produk-pinjaman`, semua halaman, produk rusak dibuang), `simulate()` (`POST /pinjaman/simulasi`), `submit()` (`POST /pinjaman/pengajuan`, multipart). DTO `SimulasiPinjamanDto` dan `PengajuanPinjamanDto` (`modules/loan/dto/`); model `LoanProduct.tryParse`, `LoanSimulation.tryParse` (jadwal angsuran ikut), `LoanApplication` (semua nullable). Produk tidak lagi ditulis tetap; **tenor** ditawarkan dari daftar standar 3/6/12/24/36 bulan yang ≤ `tenor_max_bulan` produk. **Simulasi dihitung server** (debounce 400 ms, hanya jawaban terbaru yang dipakai, validasi plafon lokal tanpa request); `LoanCalculator` dihapus. Tombol **Ajukan Pinjaman** membuka lembar konfirmasi (ringkasan, tujuan opsional, foto pendukung maks. 5 dari galeri/kamera ≤ 10 MB, PIN 6 digit tersamarkan) → overlay "Mengirim pengajuan..." → toast sukses dan kembali ke Home. Galat dipetakan: 401 atau pesan "PIN ..." → di kolom PIN dan PIN dikosongkan; 400 "masih ada pengajuan" dan 403 status bukan Aktif → toast pesan server. **Belum:** layar atur/ubah PIN (anggota tanpa PIN tidak bisa mengajukan), PDF sebagai dokumen (butuh paket `file_picker`), riwayat pengajuan, dan uji dengan akun asli.

### Tab Simpan, Pinjam, Transaksi — ✅ kode selesai (2026-11-25)

- **Simpan** (`modules/simpanan/`): `GET /simpanan/saldo` → total + tiga kartu jenis (Pokok/Wajib/Sukarela, porsi dari total). Detail per jenis: aturan tarik (Pokok/Wajib tidak dapat ditarik selama anggota aktif), tanggal tercatat/diperbarui, dan 10 mutasi terbaru jenis itu (`GET /simpanan/riwayat?jenis_simpanan=`).
- **Pinjam** (`modules/loan/`): `GET /pinjaman/riwayat` (filter `status_pengajuan`, paginasi 10) → kartu per pengajuan; detail `GET /pinjaman/riwayat/{uuid}` → rincian dana, pembayaran, produk, pengajuan (catatan koperasi), dokumen, dan jadwal angsuran (Lunas / Belum bayar / Terlambat). Data daftar tampil dulu, jadwal menyusul.
- **Transaksi** (`modules/transaksi/`): garis waktu gabungan mutasi simpanan (paginasi 20, filter Setor/Tarik di server) dan angsuran **lunas** dari pinjaman bertahap (maks. 10 pinjaman terbaru dicek detailnya). Semua status mutasi ditampilkan dengan lencana. Selama masih ada halaman mutasi berikutnya, angsuran yang lebih tua dari mutasi terlama yang termuat ditahan agar urutan waktu tidak berlubang.
- Komponen bersama baru di `core/components/`: `StatusBadge` (ikon + teks), `DetailSection`/`DetailRow`, `TabPageHeader`, `FilterChipBar`.
- **Belum diverifikasi dengan backend asli:** bentuk item `GET /pinjaman/riwayat` mengikuti `Dokumentasi_API_Frontend_Mobile.md`; nilai `status` mutasi selain `Berhasil` dan pemakaian `jenis_simpanan`/`jenis_transaksi` sebagai query belum dicoba dengan akun nyata. Tanggal diperlakukan sebagai waktu lokal.

## Melengkapi API anggota — ✅ kode selesai (2026-11-28)

Sumber: source `../API-KOPERASI` (commit 25 Nov); bila berbeda dari Postman/dokumen, yang dipakai source. **Belum diuji dengan backend dan akun sungguhan** (diuji dengan `MockClient`).

| View (route) | Controller | Endpoint |
|---|---|---|
| Keamanan `/security` | `SecurityController` | — (ubah password memakai alur lupa password; setelah sukses sesi lokal dihapus) |
| PIN Transaksi `/transaction-pin` | `TransactionPinController` | `PUT /users/pin {pin, old_pin?}` |
| Tarik Dana `/tarik-dana` | `TarikDanaController` | `GET /simpanan/saldo`, `GET /jenis-simpanan`, `GET /users/me`, `POST /pengajuan-tarik-simpanan` |
| Setoran Rutin `/setoran-rutin` | `SetoranRutinController` | `GET /jenis-simpanan`, `POST /pengajuan-simpanan` (multipart) |
| Pengajuan Saya `/pengajuan-saya` | `PengajuanSayaController` | `GET /pengajuan-tarik-simpanan/my-tarik`, `GET /pengajuan-simpanan/my-pengajuan` |
| Detail pengajuan `/pengajuan-detail` | `PengajuanDetailController` | `GET` dan `DELETE /pengajuan-(tarik-)simpanan/{uuid}` |
| Pinjam → Kredit Barang `/pinjaman` | `PembiayaanListController` | `GET /pembiayaan/riwayat` |
| Simulasi Kredit `/kredit-barang-simulasi` | `PembiayaanSimulasiController` | `POST /pembiayaan/simulasi` |
| Data Barang `/kredit-barang-ajukan` | `PengajuanPembiayaanController` | `POST /pembiayaan/pengajuan` (multipart) |
| Detail Kredit `/kredit-barang-detail` | `PembiayaanDetailController` | `GET /pembiayaan/riwayat/{uuid}` |
| Ubah Data Diri | `EditPersonalController` | `PATCH /users/me` (+ tempat/tanggal lahir, jenis kelamin, agama, kode pos, jabatan) |
| Kartu Anggota | `MemberCardController` | PNG dibuat di app (`RepaintBoundary` 3x), disimpan dengan `gal` |

Perbaikan integrasi: foto profil memakai `foto_profil_url` bertanda tangan; 401 karena PIN tidak lagi me-refresh/mengulang request; `Info.plist` diberi izin kamera/galeri; manifest utama Android diberi izin `INTERNET` (sebelumnya hanya debug/profile, sehingga build release tidak bisa menghubungi API).

**Keputusan:** brand marun-krem tetap; notifikasi data contoh dibiarkan; kartu diunduh sebagai gambar; lampiran hanya foto; pelunasan dipercepat ditunda (pembayaran lewat potong gaji, ditampilkan sebagai pelacak proses); kredit barang selalu `cara_bayar = Potong Gaji`; penarikan hanya dari Sukarela/Khusus; no. rekening tetap read-only. Menu Home menjadi Simpan, Pinjam, Tarik Dana, Kredit Barang.

**Permintaan untuk backend:**
1. **Keamanan:** `PATCH /users/me` menerima `pin` dan menimpanya tanpa memeriksa PIN lama; `verifyUserPin` tidak membatasi percobaan; ganti rekening tidak butuh PIN.
2. **Keamanan:** pengajuan pembiayaan menerima `biaya_administrasi` dan `adm_pickup` dari klien.
3. `jenis_simpanan_uuid` di `/simpanan/saldo`; `pin_configured` di `/users/me`; biaya admin tarik lewat API.
4. Dokumen tidak sesuai source: bentuk respons saldo; lampiran pinjaman bernama `dokumen`; `/simpanan-wajib/nominal` khusus pengurus.
5. Pelunasan potong gaji: `metode_pembayaran` baru menerima Transfer/Tunai, dan detail pinjaman belum memuat status pelunasan.
6. API notifikasi, departemen, ubah password, lupa PIN; tambahkan pelunasan ke Postman.

## 4. Komponen yang akan dibuat / diubah

```
lib/app/
├─ config/app_config.dart                      (✅ wiring DI: SessionStorage, ApiClient, 5 service, SessionService di getIt)
├─ data/
│  ├─ local/session_storage.dart               (✅ get_storage; local data source)
│  └─ network/  api_constants, api_client, api_response   (✅ klien HTTP dan pendukung remote data source)
├─ core/
│  ├─ errors/api_exception.dart                (✅ tipe error API/jaringan, dipakai UI dan util)
│  ├─ constants/app_constants.dart             (✅ allowedRoles)
│  ├─ components/app_shimmer.dart              (✅ AppShimmer, ShimmerBox, ShimmerListItem, ShimmerList, ShimmerCard, ShimmerLines)
│  └─ utils/app_utils.dart                     (✅ showSuccess/showError/showWarning lewat fluttertoast; ⏳ validasi gambar bersama)
├─ services/  auth_, registration_, user_, simpanan_, master_service   (✅ dipecah dari ApiService)
├─ services/session_service.dart               (✅ profil bersama + user login tersimpan)
├─ modules/
│  ├─ login/models/auth_user.dart              (✅)
│  ├─ forgot_password/                         (✅ digabung: forgot_password, reset_otp, new_password)
│  ├─ profile/models/user_profile.dart         (✅)
│  ├─ member_card/models/member_card.dart      (✅)
│  ├─ home/models/           saldo.dart, transaksi.dart, banner.dart (Fase 3)
│  ├─ register/                                (✅ digabung: register, otp, create_password, complete_profile, bank_account, terms_agreement, password_success)
│  │   ├─ bindings/ controllers/ views/ (+ views/widgets: bank_picker_sheet, terms_sheet)
│  │   └─ models/ registration_data.dart, bank.dart  (bank.dart diubah di Fase 5: {uuid, namaBank})
│  └─ */controllers, */bindings                (controller menerima `service`)
└─ main.dart                                   (✅ GetStorage.init + inject dependency sebelum runApp)
```
Dependensi: ✅ `http`, `http_parser`, `get_storage`, `shimmer`. Usulan berikutnya: `intl`, `qr_flutter` (opsional), `pdf` + `printing` (opsional, unduh kartu).

### Loading: shimmer (aturan untuk semua view yang memuat data)

Komponen di `core/components/app_shimmer.dart`. Pola pemakaian: `Obx(() => controller.isLoading.value ? <Shimmer…> : <konten asli>)`.

| Tempat | Placeholder |
|---|---|
| Home — kartu saldo, banner | `ShimmerCard(height: …)` |
| Home — Transaksi Terakhir, riwayat | `ShimmerList(itemCount: 4)` |
| Profil / Data Pribadi — nama, alamat, detail | `ShimmerLines(lines: 3)` |
| Kartu Anggota | `ShimmerCard` setinggi kartu |
| Picker bank (bottom sheet) | `ShimmerList` dengan item satu baris |
| Onboarding — cek sesi | `AppShimmer` + `ShimmerBox` setinggi tombol (✅ sudah dipakai) |
| Aksi Masuk / Simpan / Kirim | bukan shimmer: overlay loading (`AppUtils.runWithLoading`) |

Satu `AppShimmer` membungkus satu area (bukan per item) supaya kilau serempak.

### Loading aksi simpan/kirim — ✅ disetujui & dikerjakan (L1 overlay, L2 toast, L3 spinner bawaan)

**Tujuan:** setiap aksi yang menulis ke API (Simpan, Kirim, Masuk, Verifikasi) menampilkan loading yang jelas dan memblokir layar, bukan sekadar mengganti teks tombol. Pembedaan: **shimmer** = memuat data (baca), **overlay loading** = aksi (tulis).

**Aksi yang dicakup** (dari view yang ada):

| Aksi (view) | Endpoint | Pesan loading | Catatan |
|---|---|---|---|
| Masuk (Login) | `POST /auth/login` | "Memproses login..." | ✅ sudah |
| Kirim kode OTP / Kirim ulang (Register, OTP, Lupa Password) | `POST /auth/send-otp` | "Mengirim kode OTP..." | |
| Verifikasi OTP (OTP, Reset OTP) | `POST /auth/verify-otp` | "Memverifikasi kode..." | |
| Selanjutnya (Buat Password) | `POST /auth/register` | "Membuat akun..." | |
| Selanjutnya (Lengkapi Profil) | `PATCH /users/me` | "Menyimpan data..." | |
| Selanjutnya (Rekening Bank) | `PATCH /users/me` multipart | "Mengunggah dokumen..." | paling lama (KTP + selfie); `http` tanpa progress, jadi tanpa persen |
| Kirim Pendaftaran (S&K) | login + `PATCH /users/me` / final | "Mengirim pendaftaran..." | |
| Simpan Perubahan (Password Baru) | *(endpoint belum ada)* | "Menyimpan password..." | terblokir backend |
| Simpan Data (Edit Data Pribadi) | `PATCH /users/me` | "Menyimpan data..." | |
| Ganti foto (Profil) | `PATCH /users/me` multipart | "Mengunggah foto..." | |
| Keluar (Profil) | `POST /auth/logout` | "Keluar..." | ✅ sudah |
| Unduh Kartu Anggota | *(lokal: buat PDF)* | "Menyiapkan kartu..." | bukan API, tapi memakan waktu |

**Komponen yang dibuat**

1. `core/components/loading_overlay.dart` — `AppLoadingDialog`: kartu putih bulat di tengah, `CircularProgressIndicator` warna `AppColors.primary`, teks pesan (Poppins), latar gelap `0x661E1019` (sama dengan barrier bottom sheet yang sudah ada). Tidak bisa ditutup (tap luar maupun tombol back) memakai `PopScope(canPop: false)`.
2. `DialogUtils.showLoading/hideLoading` (sudah ada, belum dipakai) ditulis ulang memakai komponen di atas. Perbaikan di sini: ganti `WillPopScope` yang deprecated (menghapus info analyze yang tersisa); pakai flag sendiri, bukan `Get.isDialogOpen`, supaya tidak menutup dialog lain; flag di-reset saat route dihapus (mis. `Get.offAllNamed` dari callback sesi berakhir) agar tidak "macet".
3. `AppUtils.runWithLoading<T>(action, {message})` — satu pintu untuk semua controller:
   - tampilkan overlay → `await action()` → tutup overlay di `finally` → kembalikan hasil;
   - error → overlay ditutup dulu, baru `AppUtils.showError` (pesan dari `ApiException`), mengembalikan `null`;
   - **guard klik ganda**: jika sudah ada aksi berjalan, panggilan baru diabaikan;
   - **tanpa kedipan**: overlay baru muncul bila aksi belum selesai dalam ~200 ms, dan sekali tampil minimal ~400 ms.
4. Notifikasi lewat **`fluttertoast`** (bukan `Get.snackbar`), tiga fungsi di `AppUtils`: `showSuccess(message)` — toast gaya bawaan (**hitam**, tanpa warna khusus); `showError(error)` — merah; `showWarning(title, message)` — oranye (validasi dan aksi yang belum bisa). Judul di baris pertama, pesan di baris kedua; toast baru menggantikan yang sedang tampil. Paket dipasang **`^9.0.0`** karena 10.x butuh Flutter ≥ 3.44 (SDK sekarang 3.38.10); ganti ke `^10.0.2` setelah Flutter dinaikkan. Catatan platform: Android 12+ membatasi toast bawaan maksimal 2 baris (jaga pesan sukses singkat); di web perlu `toastify-js` di `web/index.html`. Di tes, toast direkam lewat `test/helpers/toast_recorder.dart`.
5. Pola pemakaian di controller (navigasi dilakukan **setelah** overlay tertutup):
   ```dart
   Future<void> save() async {
     final ok = await AppUtils.runWithLoading(
       () => service.updateMe(fields),
       message: 'Menyimpan data...',
     );
     if (ok != null) { AppUtils.showSuccess('Data berhasil disimpan'); Get.back(); }
   }
   ```
6. Dihapus: flag `isLoading` + teks "Memproses..." di `LoginController`/`login_view.dart`; `ProfileController.isLoggingOut` diganti guard bawaan helper.

**Tidak dilakukan:** progress persen (paket `http` tidak menyediakan), tombol batal, atau mengubah `QuickButton`.

**Status pengerjaan**
1. ✅ `AppLoadingDialog` (`core/components/loading_overlay.dart`), `DialogUtils.showLoading/hideLoading` (token anti-flag-basi), `AppUtils.runWithLoading/isBusy/showSuccess`, 6 widget test.
2. ✅ Login dan Logout sudah memakai pola baru (flag `isLoading`, teks "Memproses...", dan `isLoggingOut` dihapus).
3. ⏳ Fase 2–6: tiap aksi baru langsung memakai pola ini (tabel di atas jadi checklist). Aksi `void` mengembalikan `true` dari closure agar bisa dibedakan dari `null` (error).

**Tes**
- Widget test: overlay muncul saat `Future` tertunda dan hilang saat selesai maupun error; klik ganda hanya menjalankan aksi sekali; tombol back tidak menutup overlay; tidak muncul bila aksi < 200 ms; overlay tertutup saat route diganti.
- Manual: emulator dengan koneksi lambat / backend dimatikan (timeout 30 dtk → overlay tertutup + pesan error).

**Keputusan (sudah diambil, sesuai rekomendasi)**

| # | Pertanyaan | Rekomendasi |
|---|---|---|
| L1 | Bentuk loading: **overlay memblokir layar** (usulan), spinner **di dalam tombol**, atau keduanya? | Overlay untuk semua aksi simpan/kirim: konsisten, juga mencakup pemicu non-tombol (ganti foto, keluar). |
| L2 | Setelah sukses, tampilkan snackbar sukses atau dialog centang? | Toast (tidak menambah langkah klik); kini lewat `fluttertoast`, bukan snackbar GetX. |
| L3 | Spinner bawaan Material (usulan) atau animasi kustom (Lottie, perlu paket baru)? | Spinner bawaan, tanpa dependensi baru. |

## 5. Strategi pengujian

- **Manual:** Postman collection sebagai acuan; jalankan backend lokal. Data uji dari Collection: akun Anggota (login `identifier` = NIPY) dan Admin.
- **Unit test:** `fromJson` semua model memakai contoh respons dari Collection (sukses + error), `ApiException.fromBody`, `ApiClient` refresh-on-401 (pakai `MockClient` dari `package:http/testing.dart`, tanpa tambahan dependensi).
- **Widget/controller test:** login (sukses/gagal), edit profil (error validasi per field), alur registrasi dengan repository palsu.
- Tambahkan fixture JSON di `test/fixtures/` dari contoh respons Postman.

## 6. Pertanyaan terbuka (perlu keputusan sebelum Fase 5–6)

| # | Pertanyaan | Rekomendasi |
|---|------------|-------------|
| 1 | ~~Urutan registrasi~~ | **Terjawab:** backend memakai alur 6 langkah dengan `registration_token`; urutan layar app tidak diubah. |
| 2 | Endpoint reset password: kapan tersedia? Apa nama/format-nya? | Minta `POST /auth/reset-password` + parameter `purpose` di OTP. |
| 3 | ~~**NIK**~~ | **Terjawab:** `nik` (16 digit, unik) dikirim di langkah 4. |
| 4 | ~~**Tanda tangan** (PNG) di S&K~~ | **Terjawab:** `tanda_tangan` (PNG) dikirim di langkah 6 bersama `agree_terms` dan `terms_uuid`. |
| 5 | **Departemen**: tidak ada master endpoint; daftar saat ini hardcode (“Teknik Informatika”, ...) sedangkan API contoh memakai "IT". Pakai teks bebas / master baru? | Tambah master departemen, sementara tetap hardcode. |
| 6 | Status setelah pendaftaran selesai: **"Menunggu Verifikasi"** (terjawab); apakah admin tetap perlu `PATCH /admin/users/:id/verify`, dan apa yang ditampilkan app untuk anggota belum "Aktif"? | Saat ini: kembali ke login + pesan "menunggu verifikasi admin". Layar khusus belum ada. |
| 7 | Role non-Anggota login di app ini: tolak atau izinkan? | Tolak dengan pesan. |
| 8 | Notifikasi (badge Home): akan ada endpoint? | Sembunyikan badge dahulu. |
| 9 | Bentuk item `GET /simpanan/saldo` (contoh kosong) dan apakah `foto_profil` (`storage/...`) bisa diakses publik atau perlu token? | Cek 1 panggilan nyata. |
| 10 | Unit kerja (`unit`) & pemilik rekening di Data Pribadi: tidak ada field. | Pemilik rekening = `nama_lengkap`; `unit` disembunyikan. |

## 7. Di luar scope (endpoint ada, belum ada view)

> Diperbarui 2026-11-28: pengajuan simpanan, tarik simpanan, pembiayaan, dan PIN sudah punya view (lihat bagian "Melengkapi API anggota"). Yang masih di luar scope hanya endpoint admin dan pelunasan dipercepat.

Simpanan lanjutan (jenis simpanan, pengajuan simpanan, pengajuan tarik, simpanan pokok/wajib) · Pinjaman & pembiayaan (produk, simulasi, pengajuan, riwayat) · Payroll · Laporan/rekonsiliasi/dashboard admin · Manajemen user, role, audit log, master bank, S&K, banner (admin CRUD).
Tab `Simpan`, `Pinjam`, `Transaksi` sudah punya view (lihat bagian di atas); sisanya menunggu desain view. Repository di Fase 0 sengaja dibuat per domain agar penambahannya hanya menambah file.

## 8. Estimasi & urutan ringkas

| Fase | Isi | Estimasi | Bergantung pada |
|---|---|---|---|
| 0 | Fondasi jaringan | 1–2 hari | — |
| 1 | Login, sesi, logout | 1 hari | 0 |
| 2 | Profil, data pribadi, kartu anggota | 1–1.5 hari | 1 |
| 3 | Home | 1 hari | 1 (saldo: pertanyaan #9) |
| 4 | Edit profil & foto | 1 hari | 2 |
| 5 | Registrasi 6 langkah | 2–3 hari | 0, 1; pertanyaan #1, #3–#6 |
| 6 | Lupa password | 0.5 hari + backend | pertanyaan #2 |

Total ≈ 8–10 hari kerja (tanpa waktu tunggu backend).
