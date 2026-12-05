import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';
import 'package:koperasi/app/modules/home/controllers/home_controller.dart';
import 'package:koperasi/app/modules/home/models/home_banner.dart';
import 'package:koperasi/app/modules/home/views/widgets/home_banner_carousel.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

Map<String, dynamic> _b(String title, int? pos,
        {bool? active = true, String? image = 'https://img.test/a.jpg'}) =>
    {
      'uuid': 'id-$title',
      'title': title,
      'image_url': image,
      'position': pos,
      'is_active': active,
      'created_at': '2026-11-14 11:34:55',
    };

Map<String, dynamic> _list(List<Map<String, dynamic>> items, {Map<String, dynamic>? meta}) =>
    {'success': true, 'data': items, 'meta': meta};

HomeController _ctrl(TestApi api, [Duration interval = const Duration(seconds: 5)]) =>
    HomeController(
      simpanan: api.simpanan,
      master: api.master,
      session: api.sessionService(),
      autoPlayInterval: interval,
    );

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
  });
  tearDown(Get.reset);

  group('model HomeBanner', () {
    test('parse lengkap (contoh backend)', () {
      final b = HomeBanner.fromJson(_b('Selamat Datang', 1));
      expect(b.title, 'Selamat Datang');
      expect(b.position, 1);
      expect(b.isActive, isTrue);
      expect(b.createdAt, DateTime(2026, 11, 14, 11, 34, 55));
      expect(b.isDisplayable, isTrue);
    });

    test('field hilang / tipe aneh tidak crash', () {
      final b = HomeBanner.fromJson({'position': '3', 'is_active': 'false', 'image_url': 5});
      expect(b.position, 3);
      expect(b.isActive, isFalse);
      expect(b.imageUrl, '5');
      expect(b.isDisplayable, isFalse);
      expect(HomeBanner.fromJson({}).isDisplayable, isFalse);
      expect(HomeBanner.fromJson({'image_url': 'x'}).isDisplayable, isTrue); // is_active hilang → tampil
    });
  });

  group('MasterService.getBanners', () {
    test('publik (tanpa Authorization), urut posisi, buang nonaktif/tanpa gambar', () async {
      await storage.save(token: 'tok', refreshToken: 'r');
      late Uri url;
      final api = buildApi(storage, (http.Request req) async {
        url = req.url;
        expect(req.headers.containsKey('Authorization'), isFalse);
        return jsonResponse(200, _list([
          _b('C', 3),
          _b('Nonaktif', 2, active: false),
          _b('TanpaGambar', 1, image: null),
          _b('TanpaPosisi', null),
          _b('A', 1),
          _b('B', 2),
        ]));
      });

      final banners = await api.master.getBanners();
      expect(banners.map((b) => b.title), ['A', 'B', 'C', 'TanpaPosisi']);
      expect(url.path, '/api/v1/banners');
      expect(url.queryParameters, {'page': '1', 'limit': '10'});
    });

    test('mengambil semua halaman', () async {
      final pages = <String>[];
      final api = buildApi(storage, (req) async {
        final page = int.parse(req.url.queryParameters['page']!);
        pages.add('$page');
        return jsonResponse(200, _list([_b('P$page', page)],
            meta: {'total': 2, 'page': page, 'limit': 10, 'totalPages': 2}));
      });
      final banners = await api.master.getBanners();
      expect(pages, ['1', '2']);
      expect(banners.map((b) => b.title), ['P1', 'P2']);
    });

    test('data null / kosong → daftar kosong; error server dilempar', () async {
      expect(await buildApi(storage, (_) async => jsonResponse(200, {'data': null})).master.getBanners(), isEmpty);
      expect(await buildApi(storage, (_) async => jsonResponse(200, _list([]))).master.getBanners(), isEmpty);
      await expectLater(
        buildApi(storage, (_) async => jsonResponse(500, {'error': {'code': 'X', 'message': 'Server error'}})).master.getBanners(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('HomeBannerCarousel', () {
    Future<void> pumpCarousel(WidgetTester tester, HomeController c) => tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: HomeBannerCarousel(controller: c),
              ),
            ),
          ),
        );

    Future<void> finish(WidgetTester tester, HomeController c) async {
      await tester.pumpWidget(const SizedBox()); // lepas widget dulu
      c.onClose(); // hentikan timer auto-play
    }

    testWidgets('memuat → shimmer; sukses → carousel, judul, dan titik indikator', (tester) async {
      final gate = Completer<void>();
      final api = buildApi(storage, homeRouter(banners: (_) async {
        await gate.future;
        return jsonResponse(200, _list([_b('Banner Satu', 1), _b('Banner Dua', 2), _b('Banner Tiga', 3)]));
      }));
      final c = Get.put(_ctrl(api, const Duration(hours: 1)));
      await pumpCarousel(tester, c);
      await tester.pump();

      expect(find.byType(ShimmerBox), findsOneWidget);
      expect(find.byType(PageView), findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('Banner Satu'), findsOneWidget);
      expect(c.banners, hasLength(3));
      expect(c.bannerIndex.value, 0);

      // geser manual ke banner berikutnya
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.bannerIndex.value, 1);
      expect(find.text('Banner Dua'), findsOneWidget);

      await finish(tester, c);
    });

    testWidgets('auto-play berpindah banner sesuai interval & kembali ke awal', (tester) async {
      final api = buildApi(storage, homeRouter(banners: (_) async => jsonResponse(200, _list([_b('A', 1), _b('B', 2)]))));
      final c = Get.put(_ctrl(api, const Duration(seconds: 2)));
      await pumpCarousel(tester, c);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.bannerIndex.value, 0);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.bannerIndex.value, 1);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.bannerIndex.value, 0);

      await finish(tester, c);
    });

    testWidgets('satu banner → tanpa indikator & tanpa auto-play', (tester) async {
      final api = buildApi(storage, homeRouter(banners: (_) async => jsonResponse(200, _list([_b('Satu-satunya', 1)]))));
      final c = Get.put(_ctrl(api, const Duration(seconds: 1)));
      await pumpCarousel(tester, c);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Satu-satunya'), findsOneWidget);
      expect(find.byType(Container).evaluate().where((e) {
        final w = e.widget as Container;
        return w.constraints?.maxWidth == 10 && w.constraints?.maxHeight == 10;
      }), isEmpty);
      await tester.pump(const Duration(seconds: 3)); // tidak ada timer yang jalan
      expect(c.bannerIndex.value, 0);

      await finish(tester, c);
    });

    testWidgets('kosong → bagian disembunyikan', (tester) async {
      final api = buildApi(storage, homeRouter(banners: (_) async => jsonResponse(200, _list([]))));
      final c = Get.put(_ctrl(api));
      await pumpCarousel(tester, c);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(PageView), findsNothing);
      expect(find.byType(ShimmerBox), findsNothing);
      expect(c.bannersError.value, isNull);

      await finish(tester, c);
    });

    testWidgets('gagal → bagian disembunyikan, error tercatat; muat ulang berhasil', (tester) async {
      var fail = true;
      final api = buildApi(storage, homeRouter(banners: (_) async => fail
          ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Server bermasalah'}})
          : jsonResponse(200, _list([_b('Pulih', 1)]))));
      final c = Get.put(_ctrl(api));
      await pumpCarousel(tester, c);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(PageView), findsNothing);
      expect(c.bannersError.value, 'Server bermasalah');
      expect(c.isLoadingBanners.value, isFalse);

      fail = false;
      await c.loadBanners();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Pulih'), findsOneWidget);
      expect(c.bannersError.value, isNull);

      await finish(tester, c);
    });
  });
}
