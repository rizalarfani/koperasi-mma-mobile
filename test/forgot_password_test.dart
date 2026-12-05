import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/forgot_password/controllers/forgot_password_controller.dart';
import 'package:koperasi/app/modules/forgot_password/controllers/new_password_controller.dart';
import 'package:koperasi/app/modules/forgot_password/controllers/reset_otp_controller.dart';
import 'package:koperasi/app/modules/forgot_password/dto/reset_password_dto.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

const _token =
    'a89ce5f6bd52ebc50c601570baf7cc04f39ae0aeb91100e4c6310fd56c9ad306';
const _genericMsg =
    'Jika email Anda terdaftar dan aktif, kode OTP telah dikirimkan ke email Anda.';

Map<String, dynamic> _ok(Map<String, dynamic>? data) => {
  'success': true,
  'statusCode': 200,
  'message': 'ok',
  'data': data,
  'meta': null,
};

Map<String, dynamic> _err(String code, String message) => {
  'success': false,
  'error': {'code': code, 'message': message},
};

class _Server {
  _Server(this.routes);
  final Map<String, Future<http.Response> Function(http.Request)> routes;
  final log = <http.Request>[];

  Future<http.Response> call(http.Request req) {
    log.add(req);
    for (final e in routes.entries) {
      if (req.url.path.endsWith(e.key)) return e.value(req);
    }
    return Future.value(jsonResponse(404, _err('NOT_FOUND', 'tidak ada rute')));
  }

  List<http.Request> to(String s) =>
      log.where((r) => r.url.path.endsWith(s)).toList();
  Map<String, dynamic> body(String s) =>
      jsonDecode(to(s).single.body) as Map<String, dynamic>;
}

void main() {
  late SessionStorage storage;
  late ToastRecorder toasts;
  ResetOtpController? createdOtp;

  setUp(() async {
    storage = await newSessionStorage();
    toasts = ToastRecorder();
  });
  tearDown(() {
    toasts.dispose();
    Get.reset();
  });

  // ===================================================================== DTO

  test(
    'ResetPasswordDto: body memakai reset_token, password, confirm_password',
    () {
      const dto = ResetPasswordDto(
        resetToken: _token,
        password: 'Password123!',
        confirmPassword: 'Password123!',
      );
      expect(dto.toJson(), {
        'reset_token': _token,
        'password': 'Password123!',
        'confirm_password': 'Password123!',
      });
    },
  );

  // ================================================================= service

  group('AuthService lupa password', () {
    test(
      'requestPasswordReset: POST /auth/forgot-password {email} tanpa Authorization',
      () async {
        await storage.save(token: 'tok', refreshToken: 'r');
        final server = _Server({
          '/auth/forgot-password': (_) async => http.Response(
            jsonEncode({
              'success': true,
              'statusCode': 200,
              'message': _genericMsg,
              'data': null,
              'meta': null,
            }),
            200,
          ),
        });

        await buildApi(
          storage,
          server.call,
        ).auth.requestPasswordReset('b@x.com');

        final req = server.log.single;
        expect(req.method, 'POST');
        expect(req.url.path, '/api/v1/auth/forgot-password');
        expect(req.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(req.body), {'email': 'b@x.com'});
      },
    );

    test(
      'requestPasswordReset: 429 rate limit → pesan server apa adanya',
      () async {
        final server = _Server({
          '/auth/forgot-password': (_) async => jsonResponse(
            429,
            _err('TOO_MANY_REQUESTS', 'Terlalu banyak percobaan'),
          ),
        });
        await expectLater(
          buildApi(storage, server.call).auth.requestPasswordReset('b@x.com'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'status', 429)
                .having((e) => e.message, 'pesan', 'Terlalu banyak percobaan'),
          ),
        );
      },
    );

    test('verifyPasswordResetOtp: mengembalikan reset_token', () async {
      final server = _Server({
        '/auth/forgot-password/verify': (_) async =>
            jsonResponse(200, _ok({'reset_token': _token})),
      });
      final token = await buildApi(
        storage,
        server.call,
      ).auth.verifyPasswordResetOtp(email: 'b@x.com', otp: '123456');

      expect(token, _token);
      expect(server.log.single.url.path, '/api/v1/auth/forgot-password/verify');
      expect(server.body('/auth/forgot-password/verify'), {
        'email': 'b@x.com',
        'otp': '123456',
      });
    });

    for (final data in <Map<String, dynamic>?>[
      null,
      {},
      {'reset_token': ''},
      {'reset_token': 5},
    ]) {
      test('verifyPasswordResetOtp: token $data → INVALID_RESPONSE', () async {
        final server = _Server({
          '/auth/forgot-password/verify': (_) async =>
              jsonResponse(200, _ok(data)),
        });
        await expectLater(
          buildApi(
            storage,
            server.call,
          ).auth.verifyPasswordResetOtp(email: 'b@x.com', otp: '123456'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              'INVALID_RESPONSE',
            ),
          ),
        );
      });
    }

    test('verifyPasswordResetOtp: OTP salah (400) → pesan server', () async {
      final server = _Server({
        '/auth/forgot-password/verify': (_) async =>
            jsonResponse(400, _err('BAD_REQUEST', 'Kode OTP tidak valid.')),
      });
      await expectLater(
        buildApi(
          storage,
          server.call,
        ).auth.verifyPasswordResetOtp(email: 'b@x.com', otp: '000000'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'pesan',
            'Kode OTP tidak valid.',
          ),
        ),
      );
    });

    test('resetPassword: POST /auth/reset-password dengan body DTO', () async {
      final server = _Server({
        '/auth/reset-password': (_) async => jsonResponse(200, _ok(null)),
      });
      await buildApi(storage, server.call).auth.resetPassword(
        const ResetPasswordDto(
          resetToken: _token,
          password: 'Password123!',
          confirmPassword: 'Password123!',
        ),
      );

      final req = server.log.single;
      expect(req.url.path, '/api/v1/auth/reset-password');
      expect(req.headers.containsKey('Authorization'), isFalse);
      expect(server.body('/auth/reset-password')['reset_token'], _token);
    });

    test('resetPassword: token kedaluwarsa (400) → ApiException', () async {
      final server = _Server({
        '/auth/reset-password': (_) async => jsonResponse(
          400,
          _err(
            'BAD_REQUEST',
            'Token reset password tidak valid atau telah kedaluwarsa.',
          ),
        ),
      });
      await expectLater(
        buildApi(storage, server.call).auth.resetPassword(
          const ResetPasswordDto(
            resetToken: _token,
            password: 'Password123!',
            confirmPassword: 'Password123!',
          ),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
    });
  });

  // ============================================================== controller

  Future<
    ({
      ForgotPasswordController? forgot,
      ResetOtpController? otp,
      NewPasswordController? newPassword,
    })
  >
  open(
    WidgetTester tester,
    _Server server,
    String route, {
    Object? args,
  }) async {
    final api = buildApi(storage, server.call);
    ForgotPasswordController? forgot;
    ResetOtpController? otp;
    createdOtp = null;
    NewPasswordController? np;
    GetPage<dynamic> page(String n, [VoidCallback? create]) => GetPage(
      name: n,
      page: () => const SizedBox(),
      binding: create == null ? null : BindingsBuilder(create),
    );
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/start',
        getPages: [
          page('/start'),
          page(
            AppRoutes.forgotPassword,
            () => forgot = Get.put(ForgotPasswordController(service: api.auth)),
          ),
          page(
            AppRoutes.resetOtp,
            () => otp = createdOtp = Get.put(
              ResetOtpController(service: api.auth),
            ),
          ),
          page(
            AppRoutes.newPassword,
            () => np = Get.put(NewPasswordController(service: api.auth)),
          ),
          page(AppRoutes.passwordSuccess),
        ],
      ),
    );
    await tester.pump();
    Get.toNamed(route, arguments: args);
    await tester.pumpAndSettle();
    return (forgot: forgot, otp: otp, newPassword: np);
  }

  group('ForgotPasswordController', () {
    testWidgets('email kosong / tidak valid → tanpa request', (tester) async {
      final server = _Server({});
      final c = (await open(tester, server, AppRoutes.forgotPassword)).forgot!;

      await c.verifyEmail();
      c.emailController.text = 'bukan-email';
      await c.verifyEmail();
      await tester.pump();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.forgotPassword);
      expect(toasts.messages.length, 2);
      await toasts.settle(tester);
    });

    testWidgets('sukses → ke layar OTP membawa email yang sudah di-trim', (
      tester,
    ) async {
      final server = _Server({
        '/auth/forgot-password': (_) async => jsonResponse(200, _ok(null)),
      });
      final c = (await open(tester, server, AppRoutes.forgotPassword)).forgot!;
      c.emailController.text = '  b@x.com ';

      await c.verifyEmail();
      await tester.pumpAndSettle();

      expect(server.body('/auth/forgot-password'), {'email': 'b@x.com'});
      expect(Get.currentRoute, AppRoutes.resetOtp);
      expect(Get.arguments, 'b@x.com');
      createdOtp!.stopOtpTimer();
    });

    testWidgets('server menolak (429) → tetap di halaman, toast galat', (
      tester,
    ) async {
      final server = _Server({
        '/auth/forgot-password': (_) async =>
            jsonResponse(429, _err('TOO_MANY_REQUESTS', 'Terlalu banyak')),
      });
      final c = (await open(tester, server, AppRoutes.forgotPassword)).forgot!;
      c.emailController.text = 'b@x.com';

      await c.verifyEmail();
      await tester.pump();

      expect(Get.currentRoute, AppRoutes.forgotPassword);
      expect(toasts.messages.join(' '), contains('Terlalu banyak'));
      await toasts.settle(tester);
    });
  });

  group('ResetOtpController', () {
    testWidgets('OTP kurang dari 6 digit → tanpa request', (tester) async {
      final server = _Server({});
      final c = (await open(
        tester,
        server,
        AppRoutes.resetOtp,
        args: 'b@x.com',
      )).otp!;
      c.otpController.text = '12345';

      await c.verify();
      await tester.pump();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.resetOtp);
      c.stopOtpTimer();
      await toasts.settle(tester);
    });

    testWidgets('OTP benar → ke password baru membawa reset_token', (
      tester,
    ) async {
      final server = _Server({
        '/auth/forgot-password/verify': (_) async =>
            jsonResponse(200, _ok({'reset_token': _token})),
      });
      final c = (await open(
        tester,
        server,
        AppRoutes.resetOtp,
        args: 'b@x.com',
      )).otp!;
      c.otpController.text = ' 123456 ';

      await c.verify();
      await tester.pumpAndSettle();

      expect(server.body('/auth/forgot-password/verify'), {
        'email': 'b@x.com',
        'otp': '123456',
      });
      expect(Get.currentRoute, AppRoutes.newPassword);
      expect(Get.arguments, _token);
      c.stopOtpTimer();
    });

    testWidgets('OTP salah → tetap di halaman OTP', (tester) async {
      final server = _Server({
        '/auth/forgot-password/verify': (_) async =>
            jsonResponse(400, _err('BAD_REQUEST', 'Kode OTP tidak valid.')),
      });
      final c = (await open(
        tester,
        server,
        AppRoutes.resetOtp,
        args: 'b@x.com',
      )).otp!;
      c.otpController.text = '000000';

      await c.verify();
      await tester.pump();

      expect(Get.currentRoute, AppRoutes.resetOtp);
      expect(toasts.messages.join(' '), contains('Kode OTP tidak valid'));
      c.stopOtpTimer();
      await toasts.settle(tester);
    });

    testWidgets('tanpa email di arguments → tidak memanggil server', (
      tester,
    ) async {
      final server = _Server({});
      final c = (await open(tester, server, AppRoutes.resetOtp)).otp!;
      c.otpController.text = '123456';

      await c.verify();
      await c.resend();
      await tester.pump();

      expect(server.log, isEmpty);
      c.stopOtpTimer();
      await toasts.settle(tester);
    });

    testWidgets(
      'kirim ulang sukses → kode dikosongkan, hitung mundur diulang',
      (tester) async {
        final server = _Server({
          '/auth/forgot-password': (_) async => jsonResponse(200, _ok(null)),
        });
        final c = (await open(
          tester,
          server,
          AppRoutes.resetOtp,
          args: 'b@x.com',
        )).otp!;
        c.otpController.text = '123';
        c.secondsLeft.value = 10;

        await c.resend();
        await tester.pump();

        expect(server.body('/auth/forgot-password'), {'email': 'b@x.com'});
        expect(c.otpController.text, isEmpty);
        expect(c.secondsLeft.value, 300);
        c.stopOtpTimer();
        await toasts.settle(tester);
      },
    );

    testWidgets('kirim ulang gagal → hitung mundur dan kode tidak berubah', (
      tester,
    ) async {
      final server = _Server({
        '/auth/forgot-password': (_) async =>
            jsonResponse(429, _err('TOO_MANY_REQUESTS', 'Terlalu banyak')),
      });
      final c = (await open(
        tester,
        server,
        AppRoutes.resetOtp,
        args: 'b@x.com',
      )).otp!;
      c.otpController.text = '123';
      c.secondsLeft.value = 10;

      await c.resend();
      await tester.pump();

      expect(c.otpController.text, '123');
      expect(c.secondsLeft.value, 10);
      c.stopOtpTimer();
      await toasts.settle(tester);
    });
  });

  group('NewPasswordController', () {
    Future<NewPasswordController> openNew(
      WidgetTester tester,
      _Server server, {
      Object? token = _token,
    }) async => (await open(
      tester,
      server,
      AppRoutes.newPassword,
      args: token,
    )).newPassword!;

    testWidgets('validasi: kosong, lemah, konfirmasi beda → tanpa request', (
      tester,
    ) async {
      final server = _Server({});
      final c = await openNew(tester, server);

      await c.save(); // kosong
      c.passwordController.text = 'abc';
      c.confirmController.text = 'abc';
      await c.save(); // lemah
      c.passwordController.text = 'Password123!';
      c.confirmController.text = 'Password123?';
      await c.save(); // beda
      await tester.pump();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.newPassword);
      expect(toasts.messages.length, 3);
      await toasts.settle(tester);
    });

    testWidgets('password tepat di batas (3 dari 4 kriteria) diterima', (
      tester,
    ) async {
      final server = _Server({
        '/auth/reset-password': (_) async => jsonResponse(200, _ok(null)),
      });
      final c = await openNew(tester, server);
      c.passwordController.text = 'Abcdef12'; // panjang, besar+kecil, angka
      c.confirmController.text = 'Abcdef12';

      await c.save();
      await tester.pumpAndSettle();

      expect(server.to('/auth/reset-password'), hasLength(1));
    });

    testWidgets('tanpa token di arguments → tanpa request', (tester) async {
      final server = _Server({});
      final c = await openNew(tester, server, token: null);
      c.passwordController.text = 'Password123!';
      c.confirmController.text = 'Password123!';

      await c.save();
      await tester.pump();

      expect(server.log, isEmpty);
      expect(Get.currentRoute, AppRoutes.newPassword);
      await toasts.settle(tester);
    });

    testWidgets('sukses → body benar dan pindah ke layar sukses', (
      tester,
    ) async {
      final server = _Server({
        '/auth/reset-password': (_) async => jsonResponse(200, _ok(null)),
      });
      final c = await openNew(tester, server);
      c.passwordController.text = 'Password123!';
      c.confirmController.text = 'Password123!';

      await c.save();
      await tester.pumpAndSettle();

      expect(server.body('/auth/reset-password'), {
        'reset_token': _token,
        'password': 'Password123!',
        'confirm_password': 'Password123!',
      });
      expect(Get.currentRoute, AppRoutes.passwordSuccess);
      // Sesi sudah dihapus: tombol back tidak boleh kembali ke halaman
      // sebelumnya (mis. Profil, bila password diubah saat login).
      expect(Get.key.currentState!.canPop(), isFalse);
    });

    testWidgets('token kedaluwarsa (400) → tetap di halaman, toast galat', (
      tester,
    ) async {
      final server = _Server({
        '/auth/reset-password': (_) async => jsonResponse(
          400,
          _err('BAD_REQUEST', 'Token reset password tidak valid.'),
        ),
      });
      final c = await openNew(tester, server);
      c.passwordController.text = 'Password123!';
      c.confirmController.text = 'Password123!';

      await c.save();
      await tester.pump();

      expect(Get.currentRoute, AppRoutes.newPassword);
      expect(toasts.messages.join(' '), contains('Token reset password'));
      await toasts.settle(tester);
    });

    testWidgets('password dan token tidak muncul di toast', (tester) async {
      final server = _Server({
        '/auth/reset-password': (_) async =>
            jsonResponse(500, _err('INTERNAL', 'Terjadi kesalahan server')),
      });
      final c = await openNew(tester, server);
      c.passwordController.text = 'Password123!';
      c.confirmController.text = 'Password123!';

      await c.save();
      await tester.pump();

      final all = toasts.messages.join(' ');
      expect(all, isNot(contains('Password123!')));
      expect(all, isNot(contains(_token)));
      await toasts.settle(tester);
    });
  });
}
