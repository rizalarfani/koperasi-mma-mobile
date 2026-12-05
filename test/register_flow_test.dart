import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/modules/register/controllers/bank_account_controller.dart';
import 'package:koperasi/app/modules/register/controllers/complete_profile_controller.dart';
import 'package:koperasi/app/modules/register/controllers/create_password_controller.dart';
import 'package:koperasi/app/modules/register/controllers/otp_controller.dart';
import 'package:koperasi/app/modules/register/controllers/register_controller.dart';
import 'package:koperasi/app/modules/register/controllers/terms_agreement_controller.dart';
import 'package:koperasi/app/core/components/password_strength_bar.dart';
import 'package:koperasi/app/modules/register/dto/register_complete_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_kyc_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_password_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_profile_dto.dart';
import 'package:koperasi/app/modules/register/models/bank.dart';
import 'package:koperasi/app/modules/register/models/registered_user.dart';
import 'package:koperasi/app/modules/register/models/registration_data.dart';
import 'package:koperasi/app/modules/register/views/create_password_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';
import 'package:signature/signature.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

const _token = '5c941c6c926c8497f728beedc04af0fd6e4605441d9f505411ab6f92b1d6e7a7';
const _termsUuid = '3b434aa4-5b40-4f92-8dce-dcb6770248d0';
const _bankUuid = '33c812bd-3416-468b-9293-e8cedbca5b02';

const _afterOtp = RegistrationData(
  name: 'Bastian Nazaromi',
  email: 'bastian@mail.com',
  nipy: '10.020.466',
  registrationToken: _token,
);

Map<String, dynamic> _ok(int code, Map<String, dynamic> data) =>
    {'success': true, 'statusCode': code, 'message': 'ok', 'data': data, 'meta': null};

Map<String, dynamic> _err(String code, String message, [List<Map<String, String>>? details]) => {
      'success': false,
      'error': {'code': code, 'message': message, 'details': ?details},
    };

/// Isi body sebagai teks tanpa gagal pada byte biner (multipart berisi PNG/JPG).
String _text(http.Request r) => latin1.decode(r.bodyBytes).toLowerCase();

/// Server tiruan: tiap rute dicocokkan dari akhir path; semua request dicatat.
class _Server {
  _Server(this.routes);

  final Map<String, Future<http.Response> Function(http.Request)> routes;
  final log = <http.Request>[];

  Future<http.Response> call(http.Request req) {
    log.add(req);
    for (final e in routes.entries) {
      if (req.url.path.endsWith(e.key)) return e.value(req);
    }
    return Future.value(jsonResponse(404, _err('NOT_FOUND', 'tidak ada rute tes: ${req.url.path}')));
  }

  List<http.Request> to(String suffix) => log.where((r) => r.url.path.endsWith(suffix)).toList();
  Map<String, dynamic> body(String suffix) => jsonDecode(to(suffix).single.body) as Map<String, dynamic>;
}

/// Halaman palsu per route; controller dibuat lewat binding seperti di aplikasi
/// sehingga `Get.arguments` terbaca di `onInit`.
class _Flow {
  _Flow(this.api);

  final TestApi api;
  RegisterController? register;
  OtpController? otp;
  CreatePasswordController? password;
  CompleteProfileController? profile;
  BankAccountController? bank;
  TermsAgreementController? terms;

  GetPage<dynamic> _page(String name, [VoidCallback? create]) => GetPage(
        name: name,
        page: () => const SizedBox(),
        binding: create == null ? null : BindingsBuilder(create),
      );

  List<GetPage<dynamic>> get pages => [
        _page('/start'),
        _page(AppRoutes.register, () => register = Get.put(RegisterController(service: api.registration))),
        _page(AppRoutes.otp, () => otp = Get.put(OtpController(service: api.registration))),
        _page(AppRoutes.createPassword, () => password = Get.put(CreatePasswordController(service: api.registration))),
        _page(AppRoutes.completeProfile, () => profile = Get.put(CompleteProfileController(service: api.registration))),
        _page(AppRoutes.bankAccount, () => bank = Get.put(BankAccountController(registration: api.registration, master: api.master))),
        _page(AppRoutes.termsAgreement, () => terms = Get.put(TermsAgreementController(registration: api.registration, master: api.master))),
        _page(AppRoutes.login),
      ];
}

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
  });
  tearDown(() {
    Get.reset();
  });

  // Buka aplikasi, lalu pindah ke [route] dengan [args] (controller dibuat oleh binding).
  Future<_Flow> openAt(WidgetTester tester, _Server server, String route, {Object? args}) async {
    final flow = _Flow(buildApi(storage, server.call));
    await tester.pumpWidget(GetMaterialApp(initialRoute: '/start', getPages: flow.pages));
    await tester.pump();
    Get.toNamed(route, arguments: args);
    await tester.pumpAndSettle();
    return flow;
  }

  // Encode PNG tanda tangan butuh event loop sungguhan. submit() tetap
  // dijalankan di zona fake-async (agar timer overlay loading ikut terkendali),
  // lalu event loop nyata diberi waktu menyelesaikan encode.
  Future<void> submitWithRealAsync(WidgetTester tester, TermsAgreementController c) async {
    final done = c.submit();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await done;
  }

  // ===================================================================== model

  group('RegistrationData & RegisteredUser', () {
    test('copyWith mengganti satu field; hasToken', () {
      const data = RegistrationData(name: 'A', email: 'a@b.c', nipy: '1');
      expect(data.hasToken, isFalse);
      final withToken = data.copyWith(registrationToken: _token);
      expect(withToken.hasToken, isTrue);
      expect(withToken.name, 'A');
      expect(withToken.email, 'a@b.c');
      expect(withToken.nipy, '1');
    });

    test('RegisteredUser: field penuh, kosong, dan tipe aneh tidak crash', () {
      final u = RegisteredUser.fromJson({
        'uuid': '2d91c271-43e4-4a6d-88b5-880c76c3ec8d',
        'email': 'bastian@mail.com',
        'nipy': '10.020.466',
        'status_keanggotaan': 'Menunggu Verifikasi',
      });
      expect(u.statusKeanggotaan, 'Menunggu Verifikasi');
      expect(u.nipy, '10.020.466');

      final empty = RegisteredUser.fromJson({'uuid': {}, 'email': null});
      expect(empty.uuid, isNull);
      expect(empty.email, isNull);
    });
  });

  // ================================================================== service

  group('RegistrationService', () {
    test('startRegistration: POST JSON ke /auth/register, tanpa Authorization', () async {
      await storage.save(token: 'tok', refreshToken: 'r'); // ada token pun tidak dikirim
      final server = _Server({'/auth/register': (_) async => jsonResponse(201, _ok(201, {'email': 'b@x.com'}))});
      final api = buildApi(storage, server.call);

      await api.registration.startRegistration(RegisterDto(nipy: '10.020.466', namaLengkap: 'Bastian', email: 'b@x.com'));

      final req = server.log.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/api/v1/auth/register');
      expect(req.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(req.body), {'nipy': '10.020.466', 'nama_lengkap': 'Bastian', 'email': 'b@x.com'});
    });

    test('galat validasi dari server → ApiException.fieldErrors', () async {
      final server = _Server({
        '/auth/register': (_) async => jsonResponse(400, _err('VALIDATION_ERROR', 'Data tidak valid', [
              {'field': 'email', 'message': 'Format email tidak valid'},
            ])),
      });
      await expectLater(
        buildApi(storage, server.call).registration.startRegistration(RegisterDto(nipy: '1', namaLengkap: 'A', email: 'x')),
        throwsA(isA<ApiException>()
            .having((e) => e.isValidation, 'validasi', isTrue)
            .having((e) => e.fieldErrors['email'], 'email', 'Format email tidak valid')),
      );
    });

    test('resendRegistrationOtp: POST /auth/send-otp {email}', () async {
      final server = _Server({'/auth/send-otp': (_) async => jsonResponse(200, _ok(200, {}))});
      await buildApi(storage, server.call).registration.resendRegistrationOtp('b@x.com');
      expect(server.log.single.url.path, '/api/v1/auth/send-otp');
      expect(server.body('/auth/send-otp'), {'email': 'b@x.com'});
    });

    test('verifyRegistrationOtp: mengembalikan registration_token', () async {
      final server = _Server({
        '/auth/verify-otp': (_) async =>
            jsonResponse(200, _ok(200, {'email': 'b@x.com', 'registration_token': _token, 'stage': 2})),
      });
      final token = await buildApi(storage, server.call).registration.verifyRegistrationOtp(email: 'b@x.com', otp: '630979');
      expect(token, _token);
      expect(server.body('/auth/verify-otp'), {'email': 'b@x.com', 'otp': '630979'});
    });

    test('verifyRegistrationOtp: token hilang / bukan teks → INVALID_RESPONSE', () async {
      for (final data in [<String, dynamic>{}, {'registration_token': 123}, {'registration_token': ''}]) {
        final server = _Server({'/auth/verify-otp': (_) async => jsonResponse(200, _ok(200, data))});
        await expectLater(
          buildApi(storage, server.call).registration.verifyRegistrationOtp(email: 'b@x.com', otp: '630979'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INVALID_RESPONSE')),
        );
      }
    });

    test('verifyRegistrationOtp: OTP salah → pesan server apa adanya', () async {
      final server = _Server({
        '/auth/verify-otp': (_) async => jsonResponse(400, _err('BAD_REQUEST', 'Kode OTP tidak valid')),
      });
      await expectLater(
        buildApi(storage, server.call).registration.verifyRegistrationOtp(email: 'b@x.com', otp: '000000'),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'status', 400)
            .having((e) => e.message, 'pesan', 'Kode OTP tidak valid')),
      );
    });

    test('setRegistrationPassword: kirim token + password + pin bila diisi', () async {
      final server = _Server({'/auth/register/password': (_) async => jsonResponse(200, _ok(200, {'stage': 3}))});
      await buildApi(storage, server.call).registration.setRegistrationPassword(RegisterPasswordDto(registrationToken: _token, password: 'Abcdef12!', pin: '123456'));
      expect(server.body('/auth/register/password'), {
        'registration_token': _token,
        'password': 'Abcdef12!',
        'pin': '123456',
      });
    });

    test('setRegistrationPassword: tanpa pin (opsional di server) → field pin tidak dikirim', () async {
      final server = _Server({'/auth/register/password': (_) async => jsonResponse(200, _ok(200, {'stage': 3}))});
      await buildApi(storage, server.call).registration.setRegistrationPassword(RegisterPasswordDto(registrationToken: _token, password: 'Abcdef12!'));
      expect(server.body('/auth/register/password'), {'registration_token': _token, 'password': 'Abcdef12!'});
    });

    test('setRegistrationProfile: semua field profil', () async {
      final server = _Server({'/auth/register/profile': (_) async => jsonResponse(200, _ok(200, {'stage': 4}))});
      await buildApi(storage, server.call).registration.setRegistrationProfile(RegisterProfileDto(
        registrationToken: _token,
        namaLengkap: 'Bastian',
        nik: '3271010101010001',
        jenisKelamin: 'Laki-laki',
        departemen: 'Manajemen',
        alamat: 'Jl. Contoh No. 1',
      ));
      expect(server.body('/auth/register/profile'), {
        'registration_token': _token,
        'nama_lengkap': 'Bastian',
        'nik': '3271010101010001',
        'jenis_kelamin': 'Laki-laki',
        'departemen': 'Manajemen',
        'alamat': 'Jl. Contoh No. 1',
      });
    });

    test('setRegistrationKyc: multipart publik dengan field dan dua berkas', () async {
      await storage.save(token: 'tok', refreshToken: 'r');
      final server = _Server({'/auth/register/kyc': (_) async => jsonResponse(200, _ok(200, {'stage': 5}))});
      await buildApi(storage, server.call).registration.setRegistrationKyc(RegisterKycDto(
        registrationToken: _token,
        bankUuid: _bankUuid,
        noRekening: '1234567809',
        fotoKtp: ApiFile(field: 'foto_ktp', bytes: Uint8List.fromList([1, 2, 3]), filename: 'ktp.jpg'),
        fotoSelfie: ApiFile(field: 'foto_selfie', bytes: Uint8List.fromList([4, 5, 6]), filename: 'selfie.png'),
      ));

      final req = server.log.single;
      final body = _text(req);
      expect(req.headers['content-type'], startsWith('multipart/form-data'));
      expect(req.headers.containsKey('Authorization'), isFalse);
      expect(body, contains('name="registration_token"'));
      expect(body, contains(_token));
      expect(body, contains(_bankUuid));
      expect(body, contains('name="no_rekening"'));
      expect(body, contains('name="foto_ktp"; filename="ktp.jpg"'));
      expect(body, contains('name="foto_selfie"; filename="selfie.png"'));
      expect(body, contains('content-type: image/jpeg'));
      expect(body, contains('content-type: image/png'));
    });

    test('completeRegistration: kirim persetujuan + tanda tangan PNG, kembalikan user', () async {
      final server = _Server({
        '/auth/register/complete': (_) async => jsonResponse(201, _ok(201, {
              'user': {
                'uuid': '2d91c271-43e4-4a6d-88b5-880c76c3ec8d',
                'email': 'bastian@mail.com',
                'nipy': '10.020.466',
                'status_keanggotaan': 'Menunggu Verifikasi',
              }
            })),
      });
      final user = await buildApi(storage, server.call).registration.completeRegistration(RegisterCompleteDto(
        registrationToken: _token,
        termsUuid: _termsUuid,
        tandaTangan: ApiFile(field: 'tanda_tangan', bytes: Uint8List.fromList([9, 9]), filename: 'tanda_tangan.png'),
      ));

      expect(user.statusKeanggotaan, 'Menunggu Verifikasi');
      expect(user.nipy, '10.020.466');
      final body = _text(server.log.single);
      expect(body, contains('name="agree_terms"'));
      expect(body, contains('true'));
      expect(body, contains(_termsUuid));
      expect(body, contains('name="tanda_tangan"; filename="tanda_tangan.png"'));
      expect(body, contains('content-type: image/png'));
    });

    test('completeRegistration: respons tanpa user → RegisteredUser kosong, tidak crash', () async {
      final server = _Server({'/auth/register/complete': (_) async => jsonResponse(201, _ok(201, {}))});
      final user = await buildApi(storage, server.call).registration.completeRegistration(RegisterCompleteDto(
        registrationToken: _token,
        termsUuid: _termsUuid,
        tandaTangan: ApiFile(field: 'tanda_tangan', bytes: Uint8List(1), filename: 'tanda_tangan.png'),
      ));
      expect(user.uuid, isNull);
    });
  });

  // =============================================================== controller

  group('RegisterController (langkah 1)', () {
    testWidgets('data kosong atau email salah → tidak memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.register);

      await flow.register!.sendOtp(); // semua kosong
      flow.register!.nameController.text = 'Bastian';
      flow.register!.emailController.text = 'bukan-email';
      flow.register!.nipyController.text = '10.020.466';
      await flow.register!.sendOtp();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.register);
    });

    testWidgets('sukses → kirim data awal lalu ke OTP membawa data', (tester) async {
      final server = _Server({
        '/auth/register': (_) async => jsonResponse(201, _ok(201, {'email': 'bastian@mail.com'})),
      });
      final flow = await openAt(tester, server, AppRoutes.register);
      final c = flow.register!;
      c.nameController.text = '  Bastian Nazaromi ';
      c.emailController.text = ' bastian@mail.com ';
      c.nipyController.text = '10.020.466';

      await c.sendOtp();
      await tester.pumpAndSettle();

      expect(server.body('/auth/register'), {
        'nipy': '10.020.466',
        'nama_lengkap': 'Bastian Nazaromi',
        'email': 'bastian@mail.com',
      });
      expect(Get.currentRoute, AppRoutes.otp);
      final args = Get.arguments as RegistrationData;
      expect(args.name, 'Bastian Nazaromi');
      expect(args.email, 'bastian@mail.com');
      expect(args.hasToken, isFalse);
      flow.otp!.stopOtpTimer();
    });

    testWidgets('galat validasi server → fieldErrors, tetap di halaman; hilang saat mengetik', (tester) async {
      final server = _Server({
        '/auth/register': (_) async => jsonResponse(400, _err('VALIDATION_ERROR', 'Data tidak valid', [
              {'field': 'nipy', 'message': 'NIPY maksimal 50 karakter'},
            ])),
      });
      final flow = await openAt(tester, server, AppRoutes.register);
      final c = flow.register!;
      c.nameController.text = 'Bastian';
      c.emailController.text = 'b@mail.com';
      c.nipyController.text = '1';

      await c.sendOtp();
      await tester.pump(const Duration(seconds: 1));

      expect(c.fieldErrors['nipy'], 'NIPY maksimal 50 karakter');
      expect(Get.currentRoute, AppRoutes.register);
      c.clearError('nipy');
      expect(c.fieldErrors, isEmpty);
    });

    testWidgets('email/NIPY sudah terdaftar (400 tanpa field) → tetap di halaman', (tester) async {
      final server = _Server({
        '/auth/register': (_) async => jsonResponse(400, _err('BAD_REQUEST', 'Email sudah terdaftar')),
      });
      final flow = await openAt(tester, server, AppRoutes.register);
      final c = flow.register!;
      c.nameController.text = 'Bastian';
      c.emailController.text = 'b@mail.com';
      c.nipyController.text = '1';

      await c.sendOtp();
      await tester.pump(const Duration(seconds: 1));

      expect(Get.currentRoute, AppRoutes.register);
      expect(c.fieldErrors, isEmpty);
    });
  });

  group('OtpController (langkah 2)', () {
    const data = RegistrationData(name: 'Bastian', email: 'bastian@mail.com', nipy: '1');

    testWidgets('OTP kurang dari 6 digit → tidak memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.otp, args: data);
      flow.otp!.otpController.text = '12345';

      await flow.otp!.next();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.otp);
      flow.otp!.stopOtpTimer();
    });

    testWidgets('OTP benar → ke buat password membawa registration_token', (tester) async {
      final server = _Server({
        '/auth/verify-otp': (_) async =>
            jsonResponse(200, _ok(200, {'email': 'bastian@mail.com', 'registration_token': _token, 'stage': 2})),
      });
      final flow = await openAt(tester, server, AppRoutes.otp, args: data);
      flow.otp!.otpController.text = '630979';

      await flow.otp!.next();
      await tester.pumpAndSettle();

      expect(server.body('/auth/verify-otp'), {'email': 'bastian@mail.com', 'otp': '630979'});
      expect(Get.currentRoute, AppRoutes.createPassword);
      final args = Get.arguments as RegistrationData;
      expect(args.registrationToken, _token);
      expect(args.name, 'Bastian');
      flow.otp!.stopOtpTimer();
    });

    testWidgets('OTP salah → tetap di halaman OTP, tanpa token', (tester) async {
      final server = _Server({
        '/auth/verify-otp': (_) async => jsonResponse(400, _err('BAD_REQUEST', 'Kode OTP tidak valid')),
      });
      final flow = await openAt(tester, server, AppRoutes.otp, args: data);
      flow.otp!.otpController.text = '000000';

      await flow.otp!.next();
      await tester.pump(const Duration(seconds: 1));

      expect(Get.currentRoute, AppRoutes.otp);
      flow.otp!.stopOtpTimer();
    });

    testWidgets('kirim ulang sukses → kode dikosongkan dan hitung mundur diulang', (tester) async {
      final server = _Server({'/auth/send-otp': (_) async => jsonResponse(200, _ok(200, {}))});
      final flow = await openAt(tester, server, AppRoutes.otp, args: data);
      final c = flow.otp!;
      c.otpController.text = '123';
      c.secondsLeft.value = 10;

      await c.resend();
      await tester.pump(const Duration(milliseconds: 100));

      expect(server.body('/auth/send-otp'), {'email': 'bastian@mail.com'});
      expect(c.otpController.text, isEmpty);
      expect(c.secondsLeft.value, greaterThan(250));
      c.stopOtpTimer();
    });

    testWidgets('kirim ulang ditolak (429) → hitung mundur tidak diulang', (tester) async {
      final server = _Server({
        '/auth/send-otp': (_) async => jsonResponse(429, _err('TOO_MANY_REQUESTS', 'Tunggu sebelum meminta OTP baru')),
      });
      final flow = await openAt(tester, server, AppRoutes.otp, args: data);
      final c = flow.otp!;
      c.otpController.text = '123';
      c.secondsLeft.value = 10;

      await c.resend();
      await tester.pump(const Duration(milliseconds: 100));

      expect(c.secondsLeft.value, lessThanOrEqualTo(10));
      expect(c.otpController.text, '123');
      c.stopOtpTimer();
    });
  });

  group('CreatePasswordController (langkah 3)', () {
    testWidgets('password lemah, tidak sama, atau tanpa sesi → tidak memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.createPassword, args: _afterOtp);
      final c = flow.password!;
      c.pinController.text = '123456';

      c.passwordController.text = '12345678'; // skor 2
      c.confirmController.text = '12345678';
      await c.next();

      c.passwordController.text = 'Abcdef12!';
      c.confirmController.text = 'Abcdef12?';
      await c.next();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.createPassword);
    });

    testWidgets('PIN kosong, kurang/lebih dari 6 digit, atau bukan angka → tidak memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.createPassword, args: _afterOtp);
      final c = flow.password!;
      c.passwordController.text = 'Abcdef12!';
      c.confirmController.text = 'Abcdef12!';

      for (final pin in ['', '12345', '1234567', 'abc123', '12 456']) {
        c.pinController.text = pin;
        await c.next();
      }

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.createPassword);
    });

    testWidgets('halaman dibuka tanpa token → ditolak sebelum memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.createPassword); // tanpa args
      flow.password!.passwordController.text = 'Abcdef12!';
      flow.password!.confirmController.text = 'Abcdef12!';
      flow.password!.pinController.text = '123456';

      await flow.password!.next();

      expect(server.log, isEmpty);
    });

    testWidgets('password kuat + PIN 6 digit → simpan lalu ke lengkapi profil membawa token', (tester) async {
      final server = _Server({'/auth/register/password': (_) async => jsonResponse(200, _ok(200, {'stage': 3}))});
      final flow = await openAt(tester, server, AppRoutes.createPassword, args: _afterOtp);
      final c = flow.password!;
      c.passwordController.text = 'Abcdef12!';
      c.confirmController.text = 'Abcdef12!';
      c.pinController.text = '123456';

      await c.next();
      await tester.pumpAndSettle();

      expect(server.body('/auth/register/password'), {
        'registration_token': _token,
        'password': 'Abcdef12!',
        'pin': '123456',
      });
      expect(Get.currentRoute, AppRoutes.completeProfile);
      expect((Get.arguments as RegistrationData).registrationToken, _token);
    });

    testWidgets('server menolak (403 sesi kedaluwarsa) → tetap di halaman', (tester) async {
      final server = _Server({
        '/auth/register/password': (_) async => jsonResponse(403, _err('FORBIDDEN', 'Sesi pendaftaran tidak valid')),
      });
      final flow = await openAt(tester, server, AppRoutes.createPassword, args: _afterOtp);
      flow.password!.passwordController.text = 'Abcdef12!';
      flow.password!.confirmController.text = 'Abcdef12!';
      flow.password!.pinController.text = '123456';

      await flow.password!.next();
      await tester.pump(const Duration(seconds: 1));

      expect(Get.currentRoute, AppRoutes.createPassword);
    });
  });

  group('CreatePasswordView (tampilan langkah 3)', () {
    Future<CreatePasswordController> pumpView(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = Get.put(CreatePasswordController(service: buildApi(storage, _Server({}).call).registration));
      await tester.pumpWidget(GetMaterialApp(home: const CreatePasswordView()));
      await tester.pump();
      return c;
    }

    for (final size in [const Size(360, 800), const Size(320, 640)]) {
      testWidgets('lebar ${size.width.toInt()}: bar tepat di bawah kolom password dan tidak meluap', (tester) async {
        await pumpView(tester, size);
        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(3)); // password, konfirmasi, PIN

        await tester.enterText(fields.at(0), 'Abcdef12!'); // skor 4 → label terpanjang
        await tester.pump();

        expect(find.text('Password sangat kuat'), findsWidgets);
        final bar = tester.getRect(find.byType(PasswordStrengthBar));
        final password = tester.getRect(fields.at(0));
        final confirm = tester.getRect(fields.at(1));
        expect(bar.top, greaterThanOrEqualTo(password.bottom), reason: 'bar di bawah kolom password');
        expect(bar.bottom, lessThanOrEqualTo(confirm.top), reason: 'bar di atas kolom konfirmasi');
        expect(bar.right, lessThanOrEqualTo(size.width));
        expect(tester.takeException(), isNull, reason: 'tidak boleh ada RenderFlex overflow');
      });
    }

    testWidgets('kolom PIN: tersembunyi, keyboard angka, hanya angka dan maksimal 6 digit', (tester) async {
      final c = await pumpView(tester, const Size(360, 800));
      final pinField = find.byType(TextField).at(2);

      final widget = tester.widget<TextField>(pinField);
      expect(widget.obscureText, isTrue);
      expect(widget.keyboardType, TextInputType.number);

      await tester.enterText(pinField, 'ab12cd345678');
      await tester.pump();
      expect(c.pinController.text, '123456');
    });

    testWidgets('PasswordStrengthBar: semua skor muat di lebar sempit', (tester) async {
      for (var score = 0; score <= 4; score++) {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: Center(child: SizedBox(width: 280, child: PasswordStrengthBar(score: score)))),
        ));
        expect(tester.takeException(), isNull, reason: 'skor $score meluap');
      }
    });
  });

  group('CompleteProfileController (langkah 4)', () {
    testWidgets('nama terisi dari data; NIK/departemen/alamat tidak valid → tidak memanggil server', (tester) async {
      final server = _Server({});
      final flow = await openAt(tester, server, AppRoutes.completeProfile, args: _afterOtp);
      final c = flow.profile!;
      expect(c.nameController.text, 'Bastian Nazaromi');

      c.nikController.text = '123456789012345'; // 15 digit
      await c.next();
      c.nikController.text = '3271010101010001';
      await c.next(); // departemen belum dipilih
      c.selectDepartment('Manajemen');
      await c.next(); // alamat kosong

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.completeProfile);
    });

    testWidgets('sukses → kirim profil (Perempuan) lalu ke rekening bank membawa token', (tester) async {
      final server = _Server({
        '/auth/register/profile': (_) async => jsonResponse(200, _ok(200, {'stage': 4})),
        '/master-bank': (_) async => jsonResponse(200, {'data': <Object>[], 'meta': null}),
      });
      final flow = await openAt(tester, server, AppRoutes.completeProfile, args: _afterOtp);
      final c = flow.profile!;
      c.nikController.text = '3271010101010001';
      c.selectGender(Gender.female);
      c.selectDepartment('Manajemen');
      c.addressController.text = ' Jl. Contoh No. 1 ';

      await c.next();
      await tester.pumpAndSettle();

      expect(server.body('/auth/register/profile'), {
        'registration_token': _token,
        'nama_lengkap': 'Bastian Nazaromi',
        'nik': '3271010101010001',
        'jenis_kelamin': 'Perempuan',
        'departemen': 'Manajemen',
        'alamat': 'Jl. Contoh No. 1',
      });
      expect(Get.currentRoute, AppRoutes.bankAccount);
      expect((Get.arguments as RegistrationData).registrationToken, _token);
    });

    testWidgets('NIK sudah terdaftar (validasi server) → fieldErrors["nik"], tetap di halaman', (tester) async {
      final server = _Server({
        '/auth/register/profile': (_) async => jsonResponse(400, _err('VALIDATION_ERROR', 'Data tidak valid', [
              {'field': 'nik', 'message': 'NIK wajib 16 digit'},
            ])),
      });
      final flow = await openAt(tester, server, AppRoutes.completeProfile, args: _afterOtp);
      final c = flow.profile!;
      c.nikController.text = '3271010101010001';
      c.selectDepartment('Manajemen');
      c.addressController.text = 'Jl. Contoh';

      await c.next();
      await tester.pump(const Duration(seconds: 1));

      expect(c.fieldErrors['nik'], 'NIK wajib 16 digit');
      expect(Get.currentRoute, AppRoutes.completeProfile);
      c.clearError('nik');
      expect(c.fieldErrors, isEmpty);
    });
  });

  group('BankAccountController (langkah 5)', () {
    Map<String, Future<http.Response> Function(http.Request)> banks(
      Future<http.Response> Function(http.Request) kyc,
    ) =>
        {
          '/auth/register/kyc': kyc,
          '/master-bank': (_) async => jsonResponse(200, {
                'data': [
                  {'uuid': _bankUuid, 'nama_bank': 'Bank Jateng', 'is_active': true},
                ],
                'meta': null,
              }),
        };

    testWidgets('bank, rekening, atau dokumen belum lengkap → tidak mengunggah', (tester) async {
      final server = _Server(banks((_) async => jsonResponse(200, _ok(200, {'stage': 5}))));
      final flow = await openAt(tester, server, AppRoutes.bankAccount, args: _afterOtp);
      final c = flow.bank!;

      await c.next(); // bank belum dipilih
      c.selectedBank.value = const Bank(uuid: _bankUuid, namaBank: 'Bank Jateng');
      await c.next(); // rekening kosong
      c.accountController.text = '1234567809';
      await c.next(); // dokumen belum ada
      c.ktpBytes.value = Uint8List.fromList([1, 2, 3]);
      await c.next(); // selfie belum ada

      expect(server.to('/auth/register/kyc'), isEmpty);
      expect(Get.currentRoute, AppRoutes.bankAccount);
    });

    testWidgets('sukses → unggah multipart lalu ke syarat & ketentuan membawa token', (tester) async {
      final server = _Server({
        ...banks((_) async => jsonResponse(200, _ok(200, {'stage': 5}))),
        '/terms-conditions/active': (_) async => jsonResponse(404, _err('NOT_FOUND', 'tidak ada')),
      });
      final flow = await openAt(tester, server, AppRoutes.bankAccount, args: _afterOtp);
      final c = flow.bank!;
      c.selectedBank.value = const Bank(uuid: _bankUuid, namaBank: 'Bank Jateng');
      c.accountController.text = ' 1234567809 ';
      c.ktpBytes.value = Uint8List.fromList([1, 2, 3]);
      c.selfieBytes.value = Uint8List.fromList([4, 5, 6]);

      await c.next();
      await tester.pumpAndSettle();

      final req = server.to('/auth/register/kyc').single;
      final body = _text(req);
      expect(req.headers['content-type'], startsWith('multipart/form-data'));
      expect(body, contains(_token));
      expect(body, contains(_bankUuid));
      expect(body, contains('1234567809'));
      expect(body, contains('name="foto_ktp"; filename="foto_ktp.jpg"'));
      expect(body, contains('name="foto_selfie"; filename="foto_selfie.jpg"'));
      expect(Get.currentRoute, AppRoutes.termsAgreement);
      expect((Get.arguments as RegistrationData).registrationToken, _token);
    });

    testWidgets('server menolak berkas (400) → tetap di halaman', (tester) async {
      final server = _Server(banks(
        (_) async => jsonResponse(400, _err('BAD_REQUEST', 'Format gambar tidak valid')),
      ));
      final flow = await openAt(tester, server, AppRoutes.bankAccount, args: _afterOtp);
      final c = flow.bank!;
      c.selectedBank.value = const Bank(uuid: _bankUuid, namaBank: 'Bank Jateng');
      c.accountController.text = '1234567809';
      c.ktpBytes.value = Uint8List.fromList([1]);
      c.selfieBytes.value = Uint8List.fromList([2]);

      await c.next();
      await tester.pump(const Duration(seconds: 1));

      expect(Get.currentRoute, AppRoutes.bankAccount);
    });
  });

  group('TermsAgreementController (langkah 6)', () {
    const terms = {
      'data': {
        'uuid': _termsUuid,
        'title': 'Syarat dan Ketentuan Keanggotaan Koperasi',
        'version': '1.0',
        'content': '### 1. Ketentuan Umum\nIsi umum.',
      }
    };

    Map<String, Future<http.Response> Function(http.Request)> routes(
      Future<http.Response> Function(http.Request) complete,
    ) =>
        {
          '/auth/register/complete': complete,
          '/terms-conditions/active': (_) async => jsonResponse(200, Map<String, dynamic>.from(terms)),
        };

    // Dua titik cukup untuk membuat tanda tangan tidak kosong.
    void sign(TermsAgreementController c) {
      c.signatureController.points = [
        Point(const Offset(10, 10), PointType.tap, 1),
        Point(const Offset(80, 50), PointType.move, 1),
      ];
    }

    testWidgets('tanpa tanda tangan → tidak mengirim pendaftaran', (tester) async {
      final server = _Server(routes((_) async => jsonResponse(201, _ok(201, {}))));
      final flow = await openAt(tester, server, AppRoutes.termsAgreement, args: _afterOtp);
      final c = flow.terms!;
      c.toggleAgreed(true);

      await c.submit();

      expect(server.to('/auth/register/complete'), isEmpty);
      expect(Get.currentRoute, AppRoutes.termsAgreement);
    });

    testWidgets('belum menyetujui S&K → submit diabaikan', (tester) async {
      final server = _Server(routes((_) async => jsonResponse(201, _ok(201, {}))));
      final flow = await openAt(tester, server, AppRoutes.termsAgreement, args: _afterOtp);
      sign(flow.terms!);

      await flow.terms!.submit(); // agreed masih false

      expect(server.to('/auth/register/complete'), isEmpty);
    });

    testWidgets('sukses → kirim persetujuan + tanda tangan PNG, kembali ke login', (tester) async {
      final server = _Server(routes((_) async => jsonResponse(201, _ok(201, {
            'user': {
              'uuid': '2d91c271-43e4-4a6d-88b5-880c76c3ec8d',
              'email': 'bastian@mail.com',
              'nipy': '10.020.466',
              'status_keanggotaan': 'Menunggu Verifikasi',
            }
          }))));
      final flow = await openAt(tester, server, AppRoutes.termsAgreement, args: _afterOtp);
      final c = flow.terms!;
      c.toggleAgreed(true);
      sign(c);

      await submitWithRealAsync(tester, c); // encode PNG butuh async sungguhan
      await tester.pumpAndSettle();

      final req = server.to('/auth/register/complete').single;
      final body = _text(req);
      expect(req.headers['content-type'], startsWith('multipart/form-data'));
      expect(body, contains(_token));
      expect(body, contains(_termsUuid));
      expect(body, contains('name="agree_terms"'));
      expect(body, contains('name="tanda_tangan"; filename="tanda_tangan.png"'));
      expect(body, contains('content-type: image/png'));
      expect(Get.currentRoute, AppRoutes.login);

    });

    testWidgets('sesi kedaluwarsa (403) → tetap di halaman', (tester) async {
      final server = _Server(routes(
        (_) async => jsonResponse(403, _err('FORBIDDEN', 'Sesi pendaftaran tidak valid, kedaluwarsa, atau urutan tahap salah')),
      ));
      final flow = await openAt(tester, server, AppRoutes.termsAgreement, args: _afterOtp);
      final c = flow.terms!;
      c.toggleAgreed(true);
      sign(c);

      await submitWithRealAsync(tester, c);
      await tester.pump(const Duration(seconds: 1));

      expect(Get.currentRoute, AppRoutes.termsAgreement);
    });
  });
}
