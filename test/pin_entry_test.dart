import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/modules/pin_entry/controllers/pin_entry_controller.dart';
import 'package:koperasi/app/modules/pin_entry/models/pin_request.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/pin_keypad.dart';
import 'helpers/toast_recorder.dart';

ApiException _err(int status, String message) =>
    ApiException(message: message, statusCode: status);

void main() {
  late ToastRecorder toasts;

  setUp(() => toasts = ToastRecorder());
  tearDown(() {
    toasts.dispose();
    Get.reset();
  });

  /// Aplikasi berisi halaman awal, layar PIN asli, dan layar atur PIN tiruan
  /// yang kembali dengan `true` bila tombolnya ditekan.
  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(body: Text('AWAL')),
        getPages: [
          pinEntryPage(),
          GetPage(
            name: AppRoutes.transactionPin,
            page: () => Scaffold(
              body: TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('SIMPAN PIN'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Membuka layar PIN untuk [submit]; mengembalikan future hasil `open`.
  Future<String?> Function() openPin(
    WidgetTester tester,
    Future<String> Function(String pin) submit,
  ) {
    final result = PinEntryController.open(
      PinRequest<String>(
        description: 'Ajukan setoran Rp. 100.000',
        submit: submit,
        errorTitle: 'Pengajuan gagal',
      ),
    );
    return () => result;
  }

  group('PinEntryController.isPinError', () {
    test('401 apa pun pesannya, atau pesan yang menyebut kata PIN utuh', () {
      expect(PinEntryController.isPinError(_err(401, 'Sesi')), isTrue);
      expect(
        PinEntryController.isPinError(_err(400, 'PIN belum diatur.')),
        isTrue,
      );
      expect(
        PinEntryController.isPinError(
          _err(400, 'Masih ada pengajuan pinjaman menunggu.'),
        ),
        isFalse,
        reason: '"pinjaman" bukan "PIN"',
      );
      expect(PinEntryController.isPinError(_err(500, 'Server')), isFalse);
    });
  });

  group('PinEntryView', () {
    testWidgets('judul, keterangan aksi, dan 6 titik kosong', (tester) async {
      await pumpApp(tester);
      openPin(tester, (_) async => 'ok');
      await tester.pumpAndSettle();

      expect(pinScreen, findsOneWidget);
      expect(find.text('Ajukan setoran Rp. 100.000'), findsOneWidget);
      expect(
        find.bySemanticsLabel('0 dari 6 digit PIN terisi'),
        findsOneWidget,
      );
      expect(find.text('Lupa PIN?'), findsNothing); // belum ada endpoint
    });

    testWidgets('digit ke-6 mengirim otomatis sekali dengan PIN itu; hasil '
        'dikembalikan dan layar ditutup', (tester) async {
      await pumpApp(tester);
      final sent = <String>[];
      final result = openPin(tester, (pin) async {
        sent.add(pin);
        return 'DIBUAT';
      });
      await tester.pumpAndSettle();

      await enterPin(tester, '123456');

      expect(sent, ['123456']);
      expect(await result(), 'DIBUAT');
      expect(pinScreen, findsNothing);
      expect(find.text('AWAL'), findsOneWidget);
    });

    testWidgets('pembaca layar: tombol angka dan hapus bisa diaktifkan lewat '
        'semantik', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester);
      final sent = <String>[];
      openPin(tester, (pin) async {
        sent.add(pin);
        return 'ok';
      });
      await tester.pumpAndSettle();

      for (final d in ['1', '2', '3']) {
        tester.semantics.tap(find.semantics.byLabel(d));
        await tester.pump();
      }
      expect(
        find.bySemanticsLabel('3 dari 6 digit PIN terisi'),
        findsOneWidget,
      );

      tester.semantics.tap(find.semantics.byLabel('Hapus digit'));
      await tester.pump();
      expect(
        find.bySemanticsLabel('2 dari 6 digit PIN terisi'),
        findsOneWidget,
      );

      for (final d in ['4', '5', '6', '7']) {
        tester.semantics.tap(find.semantics.byLabel(d));
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(sent, ['124567']); // digit ke-6 mengirim otomatis
      semantics.dispose();
    });

    testWidgets('kurang dari 6 digit tidak mengirim; tombol hapus mengurangi '
        'digit', (tester) async {
      await pumpApp(tester);
      final sent = <String>[];
      openPin(tester, (pin) async {
        sent.add(pin);
        return 'ok';
      });
      await tester.pumpAndSettle();
      final c = Get.find<PinEntryController>();

      for (final d in ['1', '2', '3']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      expect(c.filled.value, 3);
      await tester.tap(find.bySemanticsLabel('Hapus digit'));
      await tester.pump();
      expect(c.filled.value, 2);
      expect(
        find.bySemanticsLabel('2 dari 6 digit PIN terisi'),
        findsOneWidget,
      );
      expect(sent, isEmpty);
    });

    testWidgets('PIN salah (401) → pesan di layar tanpa toast, titik kosong, '
        'tetap di layar; percobaan berikutnya bisa berhasil', (tester) async {
      await pumpApp(tester);
      var calls = 0;
      final result = openPin(tester, (pin) async {
        if (++calls == 1) throw _err(401, 'PIN yang dimasukkan salah.');
        return 'DIBUAT';
      });
      await tester.pumpAndSettle();
      final c = Get.find<PinEntryController>();

      await enterPin(tester, '111111');
      expect(find.text('PIN yang dimasukkan salah.'), findsOneWidget);
      expect(find.text('Atur PIN'), findsNothing); // hanya untuk "belum diatur"
      expect(c.filled.value, 0);
      expect(c.shakes.value, 1);
      expect(pinScreen, findsOneWidget);
      expect(toasts.messages, isEmpty);

      // Mengetik lagi menghapus pesan.
      await tester.tap(find.text('2'));
      await tester.pump();
      expect(find.text('PIN yang dimasukkan salah.'), findsNothing);

      await enterPin(tester, '22222');
      expect(calls, 2);
      expect(await result(), 'DIBUAT');
    });

    testWidgets('PIN tidak muncul di pesan maupun toast', (tester) async {
      await pumpApp(tester);
      openPin(
        tester,
        (_) async => throw _err(401, 'PIN yang dimasukkan salah.'),
      );
      await tester.pumpAndSettle();
      await enterPin(tester, '987654');
      expect(find.textContaining('987654'), findsNothing);
      expect(toasts.messages.join(), isNot(contains('987654')));
    });

    testWidgets(
      'PIN belum diatur → tombol Atur PIN; tersimpan → pesan hilang',
      (tester) async {
        await pumpApp(tester);
        openPin(
          tester,
          (_) async => throw _err(
            400,
            'PIN belum diatur. Silakan atur PIN terlebih dahulu.',
          ),
        );
        await tester.pumpAndSettle();
        await enterPin(tester, '123456');

        expect(find.text('Atur PIN'), findsOneWidget);
        await tester.tap(find.text('Atur PIN'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('SIMPAN PIN'));
        await tester.pumpAndSettle();

        expect(pinScreen, findsOneWidget);
        expect(find.text('Atur PIN'), findsNothing);
        expect(find.textContaining('PIN belum diatur'), findsNothing);
      },
    );

    testWidgets('galat bukan PIN (mis. "pengajuan pinjaman") → toast, layar '
        'ditutup dengan null', (tester) async {
      await pumpApp(tester);
      const msg = 'Anda masih memiliki pengajuan pinjaman yang menunggu.';
      final result = openPin(tester, (_) async => throw _err(400, msg));
      await tester.pumpAndSettle();
      await enterPin(tester, '123456');

      expect(await result(), isNull);
      expect(pinScreen, findsNothing);
      expect(toasts.messages.single, contains(msg));
      await toasts.settle(tester);
    });

    testWidgets('tanpa koneksi (bukan ApiException) → toast, ditutup, null', (
      tester,
    ) async {
      await pumpApp(tester);
      final result = openPin(tester, (_) async => throw TimeoutException('x'));
      await tester.pumpAndSettle();
      await enterPin(tester, '123456');

      expect(await result(), isNull);
      expect(toasts.toasts, hasLength(1));
      await toasts.settle(tester);
    });

    testWidgets('Batal → null tanpa mengirim', (tester) async {
      await pumpApp(tester);
      final sent = <String>[];
      final result = openPin(tester, (pin) async {
        sent.add(pin);
        return 'ok';
      });
      await tester.pumpAndSettle();
      await tester.tap(find.text('1'));
      await tester.pump();
      await cancelPin(tester);

      expect(await result(), isNull);
      expect(sent, isEmpty);
    });

    testWidgets('ketukan selama mengirim diabaikan (tidak ada kiriman ganda)', (
      tester,
    ) async {
      await pumpApp(tester);
      final gate = Completer<String>();
      var calls = 0;
      openPin(tester, (_) {
        calls++;
        return gate.future;
      });
      await tester.pumpAndSettle();
      for (final d in ['1', '2', '3', '4', '5', '6', '7', '8']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      expect(calls, 1);
      gate.complete('ok');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    });

    testWidgets('satu blok di tengah layar: keypad rapat dengan titik dan '
        'di tengah horizontal', (tester) async {
      await pumpApp(tester, size: const Size(400, 900));
      openPin(tester, (_) async => 'ok');
      await tester.pumpAndSettle();

      final title = tester.getRect(find.text('Masukkan PIN Transaksi'));
      final dots = tester.getRect(
        find.bySemanticsLabel('0 dari 6 digit PIN terisi'),
      );
      final one = tester.getRect(find.text('1'));
      final zero = tester.getRect(find.text('0'));

      expect(tester.getCenter(find.text('5')).dx, closeTo(200, 1));
      expect(tester.getCenter(find.text('0')).dx, closeTo(200, 1));
      // Tidak ada ruang kosong besar antara titik dan keypad.
      expect(one.top - dots.bottom, lessThan(100));
      // Blok tidak menempel ke atas maupun ke bawah.
      expect(title.top, greaterThan(150));
      expect(900 - zero.bottom, greaterThan(100));
    });

    Size keySize(WidgetTester tester) => tester.getSize(
      find.ancestor(of: find.text('5'), matching: find.byType(Material)).first,
    );

    testWidgets('layar lapang: tombol keypad besar (88)', (tester) async {
      await pumpApp(tester, size: const Size(400, 900));
      openPin(tester, (_) async => 'ok');
      await tester.pumpAndSettle();
      expect(keySize(tester), const Size(88, 88));
    });

    testWidgets('layar pendek: tombol mengecil sampai batas bawah (64), tetap '
        'muat tanpa overflow', (tester) async {
      await pumpApp(tester, size: const Size(320, 568));
      openPin(tester, (_) async => 'ok');
      await tester.pumpAndSettle();
      expect(keySize(tester), const Size(64, 64));
      expect(tester.takeException(), isNull);
    });

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      await pumpApp(tester, size: const Size(320, 568), textScale: 1.3);
      openPin(tester, (_) async => 'ok');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('0'), findsOneWidget);
    });
  });
}
