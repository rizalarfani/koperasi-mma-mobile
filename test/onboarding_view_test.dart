import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/onboarding/controllers/onboarding_controller.dart';
import 'package:koperasi/app/modules/onboarding/views/onboarding_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

/// Layar pendek: 360×640 dp (mis. 720×1280 pada densitas 320).
const _layarPendek = Size(360, 640);
const _tinggiStatusBar = 24.0;
const _tinggiNavigationBar = 48.0;

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
  });
  tearDown(() {
    Get.reset();
  });

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    Size size = _layarPendek,
    double skalaHuruf = 1,
    Handler? handler,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(
      top: _tinggiStatusBar,
      bottom: _tinggiNavigationBar,
    );
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = skalaHuruf;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final api = buildApi(
      storage,
      handler ?? (_) async => jsonResponse(401, {}),
    );
    Get.put(OnboardingController(service: api.auth));
    await tester.pumpWidget(
      GetMaterialApp(
        home: const OnboardingView(),
        getPages: [
          GetPage(
            name: AppRoutes.login,
            page: () => const Scaffold(body: Text('halaman login')),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  void expectTombolMasukUtuh(WidgetTester tester, Size size) {
    final tombol = tester.getRect(find.byType(ElevatedButton));
    expect(tombol.top, greaterThanOrEqualTo(_tinggiStatusBar));
    expect(
      tombol.bottom,
      lessThanOrEqualTo(size.height - _tinggiNavigationBar),
    );
  }

  testWidgets(
    'layar pendek → tidak meluap, tombol "Masuk" utuh dan berfungsi',
    (tester) async {
      await pumpOnboarding(tester);

      expect(tester.takeException(), isNull);
      // Tanpa digulir: tombol sudah utuh, ilustrasi mengecil tetapi ada.
      expectTombolMasukUtuh(tester, _layarPendek);
      expect(
        tester.getSize(find.byType(SvgPicture)).height,
        inExclusiveRange(0, 300),
      );

      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('halaman login'), findsOneWidget);
    },
  );

  for (final skala in [1.3, 2.0]) {
    testWidgets(
      'layar pendek dengan huruf $skala× → tidak meluap, tombol bisa digulir',
      (tester) async {
        await pumpOnboarding(tester, skalaHuruf: skala);

        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Masuk'));
        await tester.pump();
        expectTombolMasukUtuh(tester, _layarPendek);

        await tester.tap(find.text('Masuk'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('halaman login'), findsOneWidget);
      },
    );
  }

  testWidgets('layar pendek selagi sesi diperiksa → shimmer lalu tombol', (
    tester,
  ) async {
    await storage.save(token: 't', refreshToken: 'r');
    final gate = Completer<void>();
    await pumpOnboarding(
      tester,
      handler: (_) async {
        await gate.future;
        return jsonResponse(401, {});
      },
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(ShimmerBox), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.byType(ShimmerBox), findsNothing);
    expectTombolMasukUtuh(tester, _layarPendek);
  });

  testWidgets('layar tinggi → ilustrasi tetap setinggi 300', (tester) async {
    await pumpOnboarding(tester, size: const Size(411, 891));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SvgPicture)).height, 300);
  });
}
