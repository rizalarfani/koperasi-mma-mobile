import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/components/slide_confirm_sheet.dart';
import 'package:koperasi/app/core/components/slide_to_confirm.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';

void main() {
  tearDown(Get.reset);

  final handle = find.byIcon(Icons.keyboard_double_arrow_right);

  Future<void> pumpSlide(
    WidgetTester tester,
    VoidCallback onConfirmed, {
    bool enabled = true,
    Size size = const Size(400, 300),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SlideToConfirm(
              label: 'Geser untuk menghentikan',
              onConfirmed: onConfirmed,
              enabled: enabled,
            ),
          ),
        ),
      ),
    );
  }

  double handleLeft(WidgetTester tester) => tester.getTopLeft(handle).dx;

  group('SlideToConfirm', () {
    testWidgets('digeser sampai ujung → onConfirmed tepat sekali', (
      tester,
    ) async {
      var calls = 0;
      await pumpSlide(tester, () => calls++);
      await tester.drag(handle, const Offset(600, 0)); // melebihi ujung
      await tester.pumpAndSettle();
      expect(calls, 1);

      // Sudah terkonfirmasi: geseran lagi tidak memicu ulang.
      await tester.drag(handle, const Offset(-200, 0));
      await tester.drag(handle, const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('dilepas sebelum 90% → kembali ke awal, tanpa konfirmasi', (
      tester,
    ) async {
      var calls = 0;
      await pumpSlide(tester, () => calls++);
      final start = handleLeft(tester);

      await tester.drag(handle, const Offset(150, 0)); // ±50% jarak
      await tester.pumpAndSettle();

      expect(calls, 0);
      expect(handleLeft(tester), closeTo(start, 0.5));
    });

    testWidgets('batas: tepat di bawah dan di atas ambang 90%', (tester) async {
      var calls = 0;
      await pumpSlide(tester, () => calls++); // lebar 360 → jarak 304
      const travel = 360.0 - 48 - 8;
      await tester.drag(handle, Offset(travel * 0.85, 0));
      await tester.pumpAndSettle();
      expect(calls, 0);

      await tester.drag(handle, Offset(travel * 0.95, 0));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('mengetuk pegangan atau jalur tidak mengonfirmasi', (
      tester,
    ) async {
      var calls = 0;
      await pumpSlide(tester, () => calls++);
      await tester.tap(handle);
      await tester.tap(find.text('Geser untuk menghentikan'));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });

    testWidgets('enabled=false → geseran diabaikan', (tester) async {
      var calls = 0;
      await pumpSlide(tester, () => calls++, enabled: false);
      await tester.drag(handle, const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });

    testWidgets('pembaca layar: tombol biasa, ketuk semantik mengonfirmasi', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var calls = 0;
      await pumpSlide(tester, () => calls++);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Geser untuk menghentikan')),
        containsSemantics(
          isButton: true,
          hasTapAction: true,
          label: 'Geser untuk menghentikan',
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Geser untuk menghentikan'));
      await tester.pump();

      expect(calls, 1);
      semantics.dispose();
    });

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      await pumpSlide(
        tester,
        () {},
        size: const Size(320, 400),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SlideConfirmSheet', () {
    const sheet = SlideConfirmSheet(
      title: 'Hentikan setoran rutin?',
      subtitle: 'Simpanan Hari Raya · Rp. 100.000 / bulan',
      consequences: [
        'Setoran bulanan ini akan dinonaktifkan.',
        'Saldo yang sudah terkumpul tidak berubah.',
      ],
      keepLabel: 'Tetap lanjutkan setoran',
      slideLabel: 'Geser untuk menghentikan',
    );

    Future<Future<bool>> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
      final result = sheet.show();
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('akibat dijelaskan; tombol aman maroon penuh', (tester) async {
      await open(tester);
      expect(find.text('Hentikan setoran rutin?'), findsOneWidget);
      expect(find.textContaining('Hari Raya'), findsOneWidget);
      expect(
        find.text('Setoran bulanan ini akan dinonaktifkan.'),
        findsOneWidget,
      );
      expect(
        find.text('Saldo yang sudah terkumpul tidak berubah.'),
        findsOneWidget,
      );
      final keep = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Tetap lanjutkan setoran'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(keep.color, AppColors.primary);
    });

    testWidgets('tombol aman → false', (tester) async {
      final result = await open(tester);
      await tester.tap(find.text('Tetap lanjutkan setoran'));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
      expect(find.text('Hentikan setoran rutin?'), findsNothing);
    });

    testWidgets('geser sampai ujung → true', (tester) async {
      final result = await open(tester);
      await tester.drag(
        find.byIcon(Icons.keyboard_double_arrow_right),
        const Offset(600, 0),
      );
      await tester.pumpAndSettle();
      expect(await result, isTrue);
      expect(find.text('Hentikan setoran rutin?'), findsNothing);
    });

    testWidgets('mengetuk area gelap menutup lembar → false', (tester) async {
      final result = await open(tester);
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
    });

    testWidgets('geseran setengah jalan → tetap terbuka, belum ada hasil', (
      tester,
    ) async {
      final result = await open(tester);
      var done = false;
      result.then((_) => done = true);
      await tester.drag(
        find.byIcon(Icons.keyboard_double_arrow_right),
        const Offset(120, 0),
      );
      await tester.pumpAndSettle();
      expect(done, isFalse);
      expect(find.text('Hentikan setoran rutin?'), findsOneWidget);
      // Tutup agar tes tidak menggantung.
      await tester.tap(find.text('Tetap lanjutkan setoran'));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
    });
  });
}
