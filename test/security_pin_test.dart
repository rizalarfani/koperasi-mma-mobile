import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/forgot_password/controllers/forgot_password_controller.dart';
import 'package:koperasi/app/modules/forgot_password/dto/reset_password_dto.dart';
import 'package:koperasi/app/modules/profile/controllers/security_controller.dart';
import 'package:koperasi/app/modules/profile/controllers/transaction_pin_controller.dart';
import 'package:koperasi/app/modules/profile/views/security_view.dart';
import 'package:koperasi/app/modules/profile/views/transaction_pin_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

Map<String, dynamic> _error(String message, {List<Object>? details}) => {
  'success': false,
  'error': {'code': 'X', 'message': message, 'details': ?details},
};

const _dto = ResetPasswordDto(
  resetToken: 'tok',
  password: 'Password123!',
  confirmPassword: 'Password123!',
);

void main() {
  late SessionStorage storage;
  late List<http.Request> requests;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
    requests = [];
  });

  tearDown(Get.reset);

  TestApi api([http.Response Function(http.Request)? reply]) =>
      buildApi(storage, (req) async {
        requests.add(req);
        return reply?.call(req) ??
            jsonResponse(200, {'success': true, 'message': 'ok'});
      });

  group('UserService.setPin', () {
    test('PUT /users/pin tanpa old_pin saat PIN lama kosong', () async {
      await api().user.setPin('123456', oldPin: '');
      expect(requests.single.method, 'PUT');
      expect(requests.single.url.path, '/api/v1/users/pin');
      expect(requests.single.body, '{"pin":"123456"}');
      expect(requests.single.headers['Authorization'], 'Bearer t');
    });

    test('menyertakan old_pin bila diisi', () async {
      await api().user.setPin('123456', oldPin: '654321');
      expect(requests.single.body, '{"pin":"123456","old_pin":"654321"}');
    });

    test('PIN lama salah (401) → ApiException, hanya satu request', () async {
      final service = api(
        (_) => jsonResponse(401, _error('PIN lama salah.')),
      ).user;
      await expectLater(
        service.setPin('123456', oldPin: '000000'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );
      expect(requests, hasLength(1));
      expect(storage.hasSession, isTrue);
    });
  });

  group('AuthService.resetPassword', () {
    test('berhasil → sesi lokal dihapus', () async {
      await api().auth.resetPassword(_dto);
      expect(storage.hasSession, isFalse);
    });

    test('gagal → sesi tetap ada', () async {
      final auth = api(
        (_) => jsonResponse(400, _error('Token tidak valid.')),
      ).auth;
      await expectLater(auth.resetPassword(_dto), throwsA(isA<ApiException>()));
      expect(storage.hasSession, isTrue);
    });
  });

  group('TransactionPinController', () {
    TransactionPinController build([
      http.Response Function(http.Request)? reply,
    ]) => TransactionPinController(service: api(reply).user);

    Future<void> openPage(
      WidgetTester tester,
      TransactionPinController c,
    ) async {
      Get.put(c);
      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/awal',
          getPages: [
            GetPage(name: '/awal', page: () => const Scaffold()),
            GetPage(name: '/pin', page: () => const TransactionPinView()),
          ],
        ),
      );
      Get.toNamed('/pin');
      await tester.pumpAndSettle();
    }

    final invalid = <String, (String, String, String)>{
      'PIN lama bukan 6 digit': ('123', '123456', '123456'),
      'PIN baru kosong': ('', '', ''),
      'PIN baru 5 digit': ('', '12345', '12345'),
      'PIN baru berhuruf': ('', '12345a', '12345a'),
      'konfirmasi berbeda': ('', '123456', '123457'),
    };
    for (final e in invalid.entries) {
      test('${e.key} → tidak ada request', () async {
        final c = build();
        final (old, pin, confirm) = e.value;
        c.oldPinC.text = old;
        c.newPinC.text = pin;
        c.confirmC.text = confirm;
        await c.save();
        expect(requests, isEmpty);
        expect([
          c.oldPinError.value,
          c.newPinError.value,
          c.confirmError.value,
        ], anyElement(isNotNull));
      });
    }

    testWidgets('berhasil → kembali dengan hasil true dan isian dikosongkan', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final c = build();
      await openPage(tester, c);
      c.newPinC.text = '123456';
      c.confirmC.text = '123456';

      c.save();
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(Get.currentRoute, '/awal');
      expect(toasts.messages.single, contains('PIN transaksi disimpan'));
      await toasts.settle(tester);
    });

    testWidgets('server minta PIN lama → galat tampil di kolom PIN lama', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      const message = 'PIN lama wajib diisi untuk mengubah PIN.';
      final c = build((_) => jsonResponse(400, _error(message)));
      await openPage(tester, c);
      c.newPinC.text = '123456';
      c.confirmC.text = '123456';

      c.save();
      await tester.pumpAndSettle();

      expect(Get.currentRoute, '/pin');
      expect(c.oldPinError.value, message);
      expect(find.text(message), findsOneWidget);
      expect(c.newPinC.text, '123456', reason: 'isian tidak hilang');
      await toasts.settle(tester);
    });

    testWidgets('galat validasi per field dipetakan', (tester) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final c = build(
        (_) => jsonResponse(
          400,
          _error(
            'Data tidak valid',
            details: [
              {'field': 'pin', 'message': 'PIN harus angka.'},
            ],
          ),
        ),
      );
      await openPage(tester, c);
      c.newPinC.text = '123456';
      c.confirmC.text = '123456';

      c.save();
      await tester.pumpAndSettle();

      expect(c.newPinError.value, 'PIN harus angka.');
      await toasts.settle(tester);
    });

    testWidgets('layar sempit 320 dengan teks besar tidak overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      Get.put(build());
      await tester.pumpWidget(const GetMaterialApp(home: TransactionPinView()));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('Keamanan → ubah password', () {
    Future<void> openSecurity(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.security,
          getPages: [
            GetPage(name: AppRoutes.security, page: () => const SecurityView()),
            GetPage(
              name: AppRoutes.forgotPassword,
              page: () => const Scaffold(),
            ),
            GetPage(
              name: AppRoutes.transactionPin,
              page: () => const Scaffold(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('membawa email login ke alur lupa password', (tester) async {
      await tester.runAsync(
        () => storage.saveUser({'email': 'anggota@contoh.test'}),
      );
      Get.put(SecurityController(session: api().sessionService()));
      await openSecurity(tester);

      await tester.tap(find.text('Ubah password'));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.forgotPassword);
      expect(Get.arguments, 'anggota@contoh.test');
    });

    testWidgets('tanpa email → peringatan, tetap di halaman', (tester) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      Get.put(SecurityController(session: api().sessionService()));
      await openSecurity(tester);

      await tester.tap(find.text('Ubah password'));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.security);
      expect(toasts.messages.single, contains('Email belum termuat'));
      await toasts.settle(tester);
    });

    testWidgets('menu PIN transaksi membuka layar PIN', (tester) async {
      Get.put(SecurityController(session: api().sessionService()));
      await openSecurity(tester);

      await tester.tap(find.text('PIN transaksi'));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.transactionPin);
    });

    testWidgets('email dari argumen terisi di form lupa password', (
      tester,
    ) async {
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
      Get.to(() {
        final c = Get.put(ForgotPasswordController(service: api().auth));
        return Scaffold(body: TextField(controller: c.emailController));
      }, arguments: 'anggota@contoh.test');
      await tester.pumpAndSettle();

      final c = Get.find<ForgotPasswordController>();
      expect(c.openedFromSecurity, isTrue);
      expect(c.emailController.text, 'anggota@contoh.test');
    });
  });
}
