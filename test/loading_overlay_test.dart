import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/components/loading_overlay.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
import 'package:koperasi/app/core/utils/app_utils.dart';
import 'package:koperasi/app/core/utils/dialog_utils.dart';

import 'helpers/toast_recorder.dart';

const _msg = 'Menyimpan...';

void main() {
  Object? result = 'belum';

  Future<void> pumpApp(WidgetTester tester, Future<Object?> Function() action) {
    result = 'belum';
    return tester.pumpWidget(
      GetMaterialApp(
        getPages: [
          GetPage(name: '/', page: () => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await AppUtils.runWithLoading<Object?>(action, message: _msg);
                },
                child: const Text('go'),
              ),
            ),
          )),
          GetPage(name: '/lain', page: () => const Scaffold(body: Text('halaman lain'))),
        ],
      ),
    );
  }

  Future<void> tapGo(WidgetTester tester) async {
    await tester.tap(find.text('go'));
    await tester.pump();
  }

  tearDown(() {
    Get.reset();
  });

  testWidgets('overlay muncul setelah jeda, bertahan minimal, lalu hilang', (tester) async {
    final done = Completer<Object?>();
    await pumpApp(tester, () => done.future);

    await tapGo(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(_msg), findsNothing, reason: 'belum melewati jeda 200 ms');

    await tester.pump(const Duration(milliseconds: 150)); // t = 250 ms
    expect(find.text(_msg), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    done.complete(42);
    await tester.pump();
    expect(find.text(_msg), findsOneWidget, reason: 'minimal tampil 400 ms');

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400)); // animasi tutup dialog
    expect(find.text(_msg), findsNothing);
    expect(result, 42);
    expect(AppUtils.isBusy, isFalse);
  });

  testWidgets('aksi cepat (< 200 ms) tidak menampilkan overlay', (tester) async {
    await pumpApp(tester, () async => 'ok');

    await tapGo(tester);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AppLoadingDialog), findsNothing);
    expect(result, 'ok');
  });

  testWidgets('klik ganda hanya menjalankan aksi sekali', (tester) async {
    var calls = 0;
    final done = Completer<Object?>();
    await pumpApp(tester, () {
      calls++;
      return done.future;
    });

    await tapGo(tester);
    await tester.pump(const Duration(milliseconds: 250)); // overlay tampil
    // Overlay menutup tombol; panggil langsung untuk mensimulasikan klik kedua.
    expect(await AppUtils.runWithLoading<Object?>(() async => 'kedua'), isNull);
    expect(calls, 1);

    done.complete('x');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('tombol back tidak menutup overlay', (tester) async {
    final done = Completer<Object?>();
    await pumpApp(tester, () => done.future);

    await tapGo(tester);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text(_msg), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(_msg), findsOneWidget);

    done.complete(null);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(_msg), findsNothing);
  });

  testWidgets('error → overlay tertutup, toast error berisi pesan API, hasil null', (tester) async {
    final toasts = ToastRecorder();
    addTearDown(toasts.dispose);
    final done = Completer<Object?>();
    await pumpApp(tester, () => done.future);

    await tapGo(tester);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text(_msg), findsOneWidget);

    done.completeError(ApiException(message: 'Nama lengkap terlalu pendek'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text(_msg), findsNothing);
    expect(toasts.messages, ['Gagal\nNama lengkap terlalu pendek']);
    expect(toasts.toasts.single.backgroundColor, AppColors.error.toARGB32());
    expect(result, isNull);
    expect(AppUtils.isBusy, isFalse);
    await toasts.settle(tester);
  });

  testWidgets('route diganti saat overlay terbuka → overlay berikutnya tetap bisa tampil',
      (tester) async {
    await pumpApp(tester, () async => null);

    DialogUtils.showLoading(message: 'pertama');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('pertama'), findsOneWidget);

    Get.offAllNamed('/lain'); // menghapus semua route, termasuk dialog
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('halaman lain'), findsOneWidget);
    expect(find.text('pertama'), findsNothing);

    DialogUtils.showLoading(message: 'kedua');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('kedua'), findsOneWidget);

    DialogUtils.hideLoading();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kedua'), findsNothing);
    expect(find.text('halaman lain'), findsOneWidget, reason: 'halaman tidak ikut tertutup');
  });
}
