import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';
import 'package:koperasi/app/modules/home/controllers/home_controller.dart';
import 'package:koperasi/app/modules/home/models/saldo_simpanan.dart';
import 'package:koperasi/app/modules/home/views/home_view.dart';
import 'package:koperasi/app/modules/home/views/widgets/saldo_detail_sheet.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

Map<String, dynamic> _saldo(Map<String, num> perKategori, {num? total, bool withMeta = true}) => {
      'data': [
        for (final e in perKategori.entries)
          {'uuid': 'u-${e.key}', 'jenis_simpanan': e.key, 'saldo': e.value, 'updated_at': '2026-09-29 11:13:19'},
      ],
      'meta': withMeta
          ? {'total_saldo': total ?? perKategori.values.fold<num>(0, (a, b) => a + b), 'jumlah_jenis': perKategori.length}
          : null,
    };

Map<String, dynamic> _trx(String nama, String jenis, num nominal, String at, {String status = 'Berhasil'}) => {
      'uuid': nama, 'jenis_simpanan': 'Sukarela', 'nama_simpanan': nama, 'jenis_transaksi': jenis,
      'nominal': nominal, 'status': status, 'created_at': at,
    };

HomeController _ctrl(TestApi api) => HomeController(
      simpanan: api.simpanan,
      master: api.master,
      session: api.sessionService(),
      autoPlayInterval: const Duration(hours: 1),
    );

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });
  tearDown(() {
    Get.reset();
  });

  Future<void> pumpHome(WidgetTester tester, HomeController c) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(home: HomeView()));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('SaldoDetailSheet', () {
    Future<void> pumpSheet(WidgetTester tester, SaldoSummary s) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: SaldoDetailSheet(summary: s, onClose: () {}))),
      ));
      await tester.pump(const Duration(seconds: 1)); // hitung-naik & bar selesai
    }

    testWidgets('total, tiga jenis, dan persen; tanpa chip jumlah jenis dan tanggal pembaruan', (tester) async {
      final body = _saldo({'Pokok': 500000, 'Wajib': 150000, 'Sukarela': 100000});
      await pumpSheet(tester, SaldoSummary.fromJson((body['data'] as List).cast<Map<String, dynamic>>(), body['meta'] as Map<String, dynamic>));

      expect(find.text('Rincian Simpanan'), findsOneWidget);
      expect(find.text('Rp. 750.000'), findsOneWidget); // hero (hitung-naik berakhir di total)
      expect(find.text('Pokok'), findsOneWidget);
      expect(find.text('Rp. 500.000'), findsOneWidget);
      expect(find.text('Rp. 150.000'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget); // 500/750
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('13%'), findsOneWidget);
      // Dihapus atas permintaan pengguna (2026-12-05), walau datanya ada.
      expect(find.textContaining('jenis simpanan aktif'), findsNothing);
      expect(find.textContaining('Diperbarui'), findsNothing);
      expect(find.text('Belum ada saldo simpanan.'), findsNothing);
    });

    testWidgets('kosong → Rp. 0, tiga baris 0, pesan kosong, tanpa chip jenis', (tester) async {
      await pumpSheet(tester, const SaldoSummary(totalSaldo: 0));

      expect(find.text('Rp. 0'), findsNWidgets(4)); // hero + 3 baris
      expect(find.text('Belum ada saldo simpanan.'), findsOneWidget);
      expect(find.textContaining('jenis simpanan aktif'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(find.textContaining('Diperbarui'), findsNothing);
    });

    testWidgets('jenis lain dari server ikut tampil; persen kecil "<1%"', (tester) async {
      final body = _saldo({'Pokok': 100000, 'Haji': 500});
      await pumpSheet(tester, SaldoSummary.fromJson((body['data'] as List).cast<Map<String, dynamic>>(), body['meta'] as Map<String, dynamic>));

      expect(find.text('Haji'), findsOneWidget);
      expect(find.text('<1%'), findsOneWidget);
      expect(find.text('Rp. 100.500'), findsOneWidget);
    });
  });

  group('HomeView', () {
    testWidgets('memuat → shimmer; lalu header, total saldo, dan transaksi dari API', (tester) async {
      final gate = Completer<void>();
      Future<http.Response> held(Map<String, dynamic> body) async {
        await gate.future;
        return jsonResponse(200, body);
      }

      final api = buildApi(storage, homeRouter(
        profile: (_) => held(Map<String, dynamic>.from(profileJson)),
        saldo: (_) => held(_saldo({'Wajib': 50000, 'Sukarela': 100000})),
        riwayat: (_) => held({
          'data': [
            _trx('Simpanan Wajib', 'Setor', 50000, '2026-10-01 09:00:00'),
            _trx('Penarikan Sukarela', 'Tarik', 20000, '2026-10-20 10:00:00'),
            _trx('Setoran Tertunda', 'Setor', 99999, '2026-10-25 10:00:00', status: 'Menunggu'),
            _trx('Simpanan Hari Raya', 'Setor', 250000, '2026-10-15 14:22:02'),
          ],
          'meta': null,
        }),
      ));
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await tester.pump();

      expect(find.byType(ShimmerBox), findsWidgets);
      expect(find.text('Rp. 150.000'), findsNothing);
      expect(find.text('Total saldo simpanan'), findsOneWidget);

      gate.complete();
      await settle(tester);

      expect(find.text('User Baru'), findsOneWidget);
      expect(find.text('Anggota'), findsOneWidget);
      expect(find.text('NIPY12345'), findsOneWidget);
      expect(find.text('Rp. 150.000'), findsOneWidget);

      // tertunda disaring; urut terbaru dulu
      expect(find.text('Setoran Tertunda'), findsNothing);
      final titles = ['Penarikan Sukarela', 'Simpanan Hari Raya', 'Simpanan Wajib'];
      final tops = [for (final t in titles) tester.getTopLeft(find.text(t)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('- Rp. 20.000'), findsOneWidget);
      expect(find.text('+ Rp. 250.000'), findsOneWidget);
      expect(find.text('15 Okt 2026'), findsOneWidget);
    });

    testWidgets('header langsung memakai data login tersimpan selagi profil dimuat', (tester) async {
      await storage.save(
        token: 't',
        refreshToken: 'r',
        user: {'nama_lengkap': 'Nama Tersimpan', 'role': 'Anggota', 'nipy': '777', 'status_keanggotaan': 'Aktif'},
      );
      final gate = Completer<void>();
      final api = buildApi(storage, homeRouter(profile: (_) async {
        await gate.future;
        return jsonResponse(200, Map<String, dynamic>.from(profileJson));
      }));
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await tester.pump();

      expect(find.text('Nama Tersimpan'), findsOneWidget);
      expect(find.text('777'), findsOneWidget);

      gate.complete();
      await settle(tester);
      expect(find.text('User Baru'), findsOneWidget);
      expect(find.text('Nama Tersimpan'), findsNothing);
    });

    testWidgets('saldo gagal → pesan; ketuk kartu mencoba lagi; ketuk lagi membuka rincian', (tester) async {
      var fail = true;
      final api = buildApi(storage, homeRouter(saldo: (_) async => fail
          ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Server error'}})
          : jsonResponse(200, _saldo({'Pokok': 500000, 'Wajib': 150000, 'Sukarela': 100000}))));
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);

      expect(find.textContaining('Gagal memuat saldo'), findsOneWidget);
      expect(find.byTooltip('Sembunyikan saldo'), findsNothing); // mata hanya bila ada saldo

      fail = false;
      await tester.tap(find.text('Total saldo simpanan'));
      await settle(tester);
      expect(find.text('Rp. 750.000'), findsOneWidget);
      expect(find.text('Rincian Simpanan'), findsNothing);

      await tester.tap(find.text('Total saldo simpanan'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Rincian Simpanan'), findsOneWidget);
      expect(find.text('Sukarela'), findsOneWidget);
      expect(find.text('Rp. 750.000'), findsNWidgets(2)); // kartu + hero sheet
    });

    testWidgets('transaksi kosong → pesan "Belum ada transaksi"', (tester) async {
      final api = buildApi(storage, homeRouter());
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);
      expect(find.text('Belum ada transaksi'), findsOneWidget);
    });

    testWidgets('transaksi gagal → pesan + Coba Lagi → data', (tester) async {
      var fail = true;
      final api = buildApi(storage, homeRouter(riwayat: (_) async => fail
          ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Gagal riwayat'}})
          : jsonResponse(200, {'data': [_trx('Simpanan Pokok', 'Setor', 20000, '2026-10-15 14:22:02')], 'meta': null})));
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);

      expect(find.text('Gagal riwayat'), findsOneWidget);
      // bagian lain tidak terganggu
      expect(find.text('User Baru'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Coba Lagi'));
      await settle(tester);
      expect(find.text('Simpanan Pokok'), findsOneWidget);
      expect(find.text('Gagal riwayat'), findsNothing);
    });

    testWidgets('tarik untuk muat ulang memanggil ulang saldo & riwayat', (tester) async {
      var saldoCalls = 0, riwayatCalls = 0;
      final api = buildApi(storage, homeRouter(
        saldo: (_) async {
          saldoCalls++;
          return jsonResponse(200, _saldo({'Pokok': 1000}));
        },
        riwayat: (req) async {
          riwayatCalls++;
          expect(req.url.queryParameters['limit'], '5');
          return jsonResponse(200, {'data': [], 'meta': null});
        },
      ));
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);
      expect([saldoCalls, riwayatCalls], [1, 1]);

      await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect([saldoCalls, riwayatCalls], [2, 2]);
    });

    testWidgets('lonceng notifikasi tanpa badge angka', (tester) async {
      final api = buildApi(storage, homeRouter());
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('header hanya nama dan role · NIPY: tanpa "Selamat Datang" dan tanpa centang biru', (tester) async {
      final api = buildApi(storage, homeRouter());
      final c = Get.put(_ctrl(api));
      await pumpHome(tester, c);
      await settle(tester);

      expect(find.text('User Baru'), findsOneWidget);
      expect(c.profile.value?.isVerified, isTrue); // dulu memunculkan centang
      expect(find.text('Selamat Datang'), findsNothing);
      expect(
        find.byWidgetPredicate((w) =>
            w is SvgPicture &&
            w.bytesLoader is SvgAssetLoader &&
            (w.bytesLoader as SvgAssetLoader).assetName.contains('seal_check')),
        findsNothing,
      );
    });
  });

  group('Sembunyikan saldo', () {
    Handler saldo150k() => homeRouter(saldo: (_) async => jsonResponse(200, _saldo({'Pokok': 150000})));

    test('penyimpanan: bawaan tampil, tersimpan, dan tidak ikut terhapus saat logout', () async {
      expect(storage.hideSaldo, isFalse);
      await storage.saveHideSaldo(true);
      await storage.clear();
      expect(storage.hasSession, isFalse);
      expect(storage.hideSaldo, isTrue);
    });

    testWidgets('tombol mata menyamarkan nominal dan menyimpan pilihan, tanpa membuka rincian', (tester) async {
      final c = Get.put(_ctrl(buildApi(storage, saldo150k())));
      await pumpHome(tester, c);
      await settle(tester);
      expect(find.text('Rp. 150.000'), findsOneWidget);

      await tester.tap(find.byTooltip('Sembunyikan saldo'));
      await settle(tester);
      expect(find.text('Rp. 150.000'), findsNothing);
      expect(find.text('Rp. ••••••'), findsOneWidget);
      expect(storage.hideSaldo, isTrue);
      expect(find.text('Rincian Simpanan'), findsNothing); // ketuk mata ≠ ketuk kartu

      await tester.tap(find.byTooltip('Tampilkan saldo'));
      await settle(tester);
      expect(find.text('Rp. 150.000'), findsOneWidget);
      expect(find.text('Rp. ••••••'), findsNothing);
      expect(storage.hideSaldo, isFalse);
    });

    testWidgets('pilihan tersimpan dipakai saat Home dibuka; ketuk kartu tetap membuka rincian', (tester) async {
      await storage.saveHideSaldo(true);
      final c = Get.put(_ctrl(buildApi(storage, saldo150k())));
      await pumpHome(tester, c);
      await settle(tester);

      expect(find.text('Rp. ••••••'), findsOneWidget);
      expect(find.text('Rp. 150.000'), findsNothing);
      expect(find.byTooltip('Tampilkan saldo'), findsOneWidget);

      await tester.tap(find.text('Total saldo simpanan'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Rincian Simpanan'), findsOneWidget);
      expect(find.text('Rp. 150.000'), findsWidgets); // rincian sengaja menampilkan nominal
    });

    testWidgets('layar 320 dan teks besar: nama panjang + saldo besar tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 1400);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final profile = Map<String, dynamic>.from(profileJson);
      profile['data'] = {
        ...(profileJson['data'] as Map),
        'nama_lengkap': 'Anggota Dengan Nama Lengkap Yang Sangat Panjang Sekali',
      };
      Get.put(_ctrl(buildApi(storage, homeRouter(
        profile: (_) async => jsonResponse(200, profile),
        saldo: (_) async => jsonResponse(200, _saldo({'Pokok': 9999999999999})),
      ))));
      await tester.pumpWidget(GetMaterialApp(home: HomeView()));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.textContaining('9.999.999.999.999'), findsOneWidget);
      expect(find.byTooltip('Sembunyikan saldo'), findsOneWidget);
    });
  });
}
