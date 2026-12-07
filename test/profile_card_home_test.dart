import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/edit_personal/controllers/edit_personal_controller.dart';
import 'package:koperasi/app/modules/edit_personal/views/edit_personal_view.dart';
import 'package:koperasi/app/modules/home/controllers/home_controller.dart';
import 'package:koperasi/app/modules/home/views/home_view.dart';
import 'package:koperasi/app/modules/member_card/controllers/member_card_controller.dart';
import 'package:koperasi/app/modules/member_card/views/member_card_view.dart';
import 'package:koperasi/app/modules/member_card/views/widgets/member_card_face.dart';
import 'package:koperasi/app/modules/personal_detail/controllers/personal_detail_controller.dart';
import 'package:koperasi/app/modules/personal_detail/views/personal_detail_view.dart';
import 'package:koperasi/app/modules/simpanan/controllers/simpanan_controller.dart';
import 'package:koperasi/app/modules/simpanan/views/simpanan_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';
import 'package:koperasi/app/services/session_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

Map<String, dynamic> _fullProfile() => {
  'success': true,
  'data': {
    ...(profileJson['data'] as Map<String, dynamic>),
    'tempat_lahir': 'Surabaya',
    'tanggal_lahir': '1994-08-17',
    'jenis_kelamin': 'Laki-laki',
    'agama': 'Islam',
    'kode_pos': '60271',
    'jabatan': 'Staf',
  },
};

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });
  tearDown(Get.reset);

  void screen(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('Ubah Data Diri: field tambahan', () {
    Future<EditPersonalController> build([
      Map<String, dynamic>? profile,
      WidgetTester? tester,
    ]) async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, profile ?? _fullProfile()),
      );
      final SessionService session = api.sessionService();
      if (tester == null) {
        await session.load();
      } else {
        await tester.runAsync(session.load);
      }
      return Get.put<EditPersonalController>(
        EditPersonalController(service: api.user, session: session),
      );
    }

    test('terisi dari profil dan tidak dianggap berubah', () async {
      final c = await build();
      expect(c.birthPlaceC.text, 'Surabaya');
      expect(c.birthDateC.text, '17 Agu 1994');
      expect(c.gender.value, 'Laki-laki');
      expect(c.postalCodeC.text, '60271');
      expect(c.positionC.text, 'Staf');
      expect(c.changedFields, isEmpty);
    });

    test('hanya yang berubah yang dikirim, tanggal berformat ISO', () async {
      final c = await build();
      c.birthPlaceC.text = 'Malang';
      c.religionC.text = 'Katolik';
      c.postalCodeC.text = '65111';
      c.positionC.text = 'Kepala Unit';
      c.setBirthDate(DateTime(1990, 5, 7));
      c.setGender('Perempuan');
      expect(c.changedFields, {
        'tempat_lahir': 'Malang',
        'agama': 'Katolik',
        'kode_pos': '65111',
        'jabatan': 'Kepala Unit',
        'tanggal_lahir': '1990-05-07',
        'jenis_kelamin': 'Perempuan',
      });
    });

    test('tanggal dengan jam dari server dianggap sama', () async {
      final json = _fullProfile();
      (json['data'] as Map<String, dynamic>)['tanggal_lahir'] =
          '1994-08-17T00:00:00.000';
      final c = await build(json);
      c.setBirthDate(DateTime(1994, 8, 17));
      expect(c.changedFields, isEmpty);
    });

    test(
      'nilai kosong/aneh: jenis kelamin dan tanggal tidak dikirim',
      () async {
        final c = await build({
          'data': {'jenis_kelamin': 'Lain', 'tanggal_lahir': 'bukan tanggal'},
        });
        expect(c.gender.value, isNull);
        expect(c.birthDate.value, isNull);
        expect(c.changedFields, isEmpty);
      },
    );

    testWidgets('layar sempit, teks besar: semua kolom tanpa overflow', (
      tester,
    ) async {
      screen(tester, const Size(320, 4000), textScale: 1.3);
      await build(null, tester);
      await tester.pumpWidget(const GetMaterialApp(home: EditPersonalView()));
      await tester.pump();
      for (final label in [
        'Tempat Lahir',
        'Tanggal Lahir',
        'Jenis Kelamin',
        'Agama',
        'Kode Pos',
        'Jabatan',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('kalender: memilih tanggal mengisi kolom', (tester) async {
      screen(tester, const Size(800, 2600));
      final c = await build(null, tester);
      await tester.pumpWidget(const GetMaterialApp(home: EditPersonalView()));
      await tester.pump();

      await tester.tap(find.text('17 Agu 1994'));
      await tester.pumpAndSettle();
      expect(find.text('Tanggal lahir'), findsOneWidget); // judul kalender
      await tester.tap(find.text('1995'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();

      expect(c.birthDate.value, DateTime(1995, 8, 17));
      expect(find.text('17 Agu 1995'), findsOneWidget);
    });
  });

  group('Detail Data Diri: tempat dan tanggal lahir', () {
    Future<void> show(WidgetTester tester, Map<String, dynamic> data) async {
      screen(tester, const Size(400, 2400));
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, {'data': data}),
      );
      Get.put(PersonalDetailController(session: api.sessionService()));
      await tester.pumpWidget(const GetMaterialApp(home: PersonalDetailView()));
      await tester.pumpAndSettle();
    }

    testWidgets('digabung', (tester) async {
      await show(tester, {
        'tempat_lahir': 'Surabaya',
        'tanggal_lahir': '1994-08-17',
      });
      expect(find.text('Surabaya, 17 Agu 1994'), findsOneWidget);
    });

    testWidgets('hanya tempat', (tester) async {
      await show(tester, {'tempat_lahir': 'Surabaya'});
      expect(find.text('Surabaya'), findsOneWidget);
    });
  });

  group('Unduh Kartu Anggota', () {
    late ToastRecorder toasts;
    setUp(() => toasts = ToastRecorder());
    tearDown(() => toasts.dispose());

    final png = Uint8List.fromList([1, 2, 3]);

    Future<(MemberCardController, List<(Uint8List, String)>)> open(
      WidgetTester tester, {
      Future<Uint8List?> Function()? capture,
      Object? saveError,
    }) async {
      screen(tester, const Size(400, 1400));
      final saved = <(Uint8List, String)>[];
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, memberCardJson),
      );
      final c = Get.put(
        MemberCardController(
          service: api.user,
          captureImage: capture ?? () async => png,
          saveImage: (bytes, name) async {
            if (saveError != null) throw saveError;
            saved.add((bytes, name));
          },
        ),
      );
      await tester.pumpWidget(const GetMaterialApp(home: MemberCardView()));
      await tester.pumpAndSettle();
      return (c, saved);
    }

    Future<void> tapDownload(WidgetTester tester) async {
      await tester.tap(find.text('Unduh Kartu Anggota'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('tersimpan dengan nama berisi nomor anggota', (tester) async {
      final (_, saved) = await open(tester);
      await tapDownload(tester);
      expect(saved.single.$1, png);
      expect(saved.single.$2, 'kartu-anggota-NIPY12345');
      expect(toasts.messages.single, contains('Kartu disimpan ke galeri'));
      await toasts.settle(tester);
    });

    testWidgets('izin ditolak → penjelasan, bukan galat umum', (tester) async {
      final (_, saved) = await open(
        tester,
        saveError: GalException(
          type: GalExceptionType.accessDenied,
          platformException: PlatformException(code: 'ACCESS_DENIED'),
          stackTrace: StackTrace.empty,
        ),
      );
      await tapDownload(tester);
      expect(saved, isEmpty);
      expect(toasts.messages.single, contains('Izin galeri ditolak'));
      await toasts.settle(tester);
    });

    testWidgets('kartu belum tergambar → tidak menyimpan', (tester) async {
      final (_, saved) = await open(tester, capture: () async => null);
      await tapDownload(tester);
      expect(saved, isEmpty);
      expect(toasts.messages.single, contains('belum siap'));
      await toasts.settle(tester);
    });

    testWidgets('galat tak terduga → satu toast galat', (tester) async {
      await open(tester, saveError: StateError('x'));
      await tapDownload(tester);
      expect(toasts.messages.single, contains('Gagal menyimpan kartu'));
      await toasts.settle(tester);
    });

    // Merender sungguhan: hasilnya PNG tiga kali ukuran kartu di layar.
    testWidgets('capturePng menghasilkan gambar kartu beresolusi 3x', (
      tester,
    ) async {
      final (c, _) = await open(tester);
      final size = tester.getSize(find.byKey(c.cardKey));
      final bytes = await tester.runAsync(c.capturePng);

      expect(bytes!.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      // Lebar dan tinggi ada di header IHDR.
      final header = ByteData.sublistView(bytes, 16, 24);
      expect(header.getUint32(0), (size.width * 3).ceil());
      expect(header.getUint32(4), (size.height * 3).ceil());
    });

    // Isi kartu ikut tersimpan sebagai gambar, jadi tidak boleh tertutup QR.
    testWidgets('QR tidak menutupi nomor anggota dan tanggal bergabung', (
      tester,
    ) async {
      await open(tester);
      final face = find.byType(MemberCardFace);
      final qr = tester.getRect(
        find.descendant(of: face, matching: find.byType(QrImageView)),
      );
      for (final text in ['NIPY12345', '27 Sep 2026']) {
        final rect = tester.getRect(
          find.descendant(of: face, matching: find.text(text)),
        );
        expect(rect.overlaps(qr), isFalse, reason: '$text $rect vs QR $qr');
      }
    });

    test('tanpa kartu termuat → tidak melakukan apa pun', () async {
      var captured = 0;
      final api = buildApi(storage, (_) async => jsonResponse(500, {}));
      final c = MemberCardController(
        service: api.user,
        captureImage: () async {
          captured++;
          return png;
        },
      );
      await c.downloadCard();
      expect(captured, 0);
    });
  });

  /// Aplikasi dengan [home] dan halaman pengganti untuk rute tujuan.
  Widget appWithStubs(Widget home, List<String> routes) => GetMaterialApp(
    home: home,
    getPages: [
      for (final r in routes)
        GetPage(
          name: r,
          page: () => const Scaffold(body: Text('TUJUAN')),
        ),
    ],
  );

  group('Menu cepat Home', () {
    final targets = {
      'Simpan': AppRoutes.simpanan,
      'Pinjam': AppRoutes.loanSimulation,
      'Tarik Dana': AppRoutes.tarikDana,
      'Kredit Barang': AppRoutes.pembiayaanSimulasi,
    };

    Future<void> openHome(
      WidgetTester tester, {
      Size size = const Size(400, 1200),
      double textScale = 1,
    }) async {
      screen(tester, size, textScale: textScale);
      final api = buildApi(storage, homeRouter());
      Get.put(
        HomeController(
          simpanan: api.simpanan,
          master: api.master,
          session: api.sessionService(),
        ),
      );
      await tester.pumpWidget(
        appWithStubs(const HomeView(), targets.values.toList()),
      );
      await tester.pumpAndSettle();
    }

    for (final e in targets.entries) {
      testWidgets('${e.key} membuka ${e.value}', (tester) async {
        await openHome(tester);
        await tester.tap(find.text(e.key).first);
        await tester.pumpAndSettle();
        expect(Get.currentRoute, e.value);
      });
    }

    testWidgets('menu tanpa fungsi sudah tidak ada', (tester) async {
      await openHome(tester);
      expect(find.text('Bayar'), findsNothing);
      expect(find.text('Lainnya'), findsNothing);
    });

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      await openHome(tester, size: const Size(320, 1400), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  });

  group('Tab Simpan: aksi pengajuan', () {
    final targets = {
      'Setor Rutin': AppRoutes.setoranRutin,
      'Tarik Dana': AppRoutes.tarikDana,
      'Pengajuan saya': AppRoutes.pengajuanSaya,
    };

    for (final e in targets.entries) {
      testWidgets('${e.key} tetap tersedia walau saldo gagal dimuat', (
        tester,
      ) async {
        screen(tester, const Size(320, 1200));
        final api = buildApi(
          storage,
          (_) async => jsonResponse(500, {
            'error': {'code': 'X', 'message': 'Saldo gagal'},
          }),
        );
        Get.put(SimpananController(simpanan: api.simpanan, session: api.sessionService()));
        await tester.pumpWidget(
          appWithStubs(const SimpananView(), targets.values.toList()),
        );
        await tester.pumpAndSettle();
        expect(find.text('Saldo gagal'), findsOneWidget);

        await tester.tap(find.text(e.key));
        await tester.pumpAndSettle();
        expect(Get.currentRoute, e.value);
      });
    }
  });
}
