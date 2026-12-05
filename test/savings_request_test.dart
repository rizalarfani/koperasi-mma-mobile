import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:koperasi/app/core/components/empty_state.dart';
import 'package:koperasi/app/core/components/process_tracker.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/utils/image_utils.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/home/models/saldo_simpanan.dart';
import 'package:koperasi/app/modules/simpanan/controllers/pengajuan_detail_controller.dart';
import 'package:koperasi/app/modules/simpanan/controllers/pengajuan_saya_controller.dart';
import 'package:koperasi/app/modules/simpanan/controllers/setoran_rutin_controller.dart';
import 'package:koperasi/app/modules/simpanan/controllers/tarik_dana_controller.dart';
import 'package:koperasi/app/modules/simpanan/dto/pengajuan_setoran_dto.dart';
import 'package:koperasi/app/modules/simpanan/dto/pengajuan_tarik_dto.dart';
import 'package:koperasi/app/modules/simpanan/models/jenis_simpanan.dart';
import 'package:koperasi/app/modules/simpanan/models/pengajuan.dart';
import 'package:koperasi/app/modules/simpanan/utils/pengajuan_process.dart';
import 'package:koperasi/app/modules/simpanan/utils/sumber_tarik.dart';
import 'package:koperasi/app/modules/simpanan/views/pengajuan_detail_view.dart';
import 'package:koperasi/app/modules/simpanan/views/pengajuan_saya_view.dart';
import 'package:koperasi/app/modules/simpanan/views/setoran_rutin_view.dart';
import 'package:koperasi/app/modules/simpanan/views/tarik_dana_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

Map<String, dynamic> jenisJson(
  String uuid,
  String nama,
  String kategori, {
  bool anytime = true,
  String? months,
  bool active = true,
}) => {
  'uuid': uuid,
  'nama': nama,
  'kategori': kategori,
  'bisa_ditarik_kapan_saja': anytime,
  'aturan_bulan_tarik': months,
  'is_active': active,
};

Map<String, dynamic> saldoRow(String nama, String kategori, num saldo) => {
  'jenis_simpanan': kategori,
  'nama_simpanan': nama,
  'saldo': saldo,
};

Map<String, dynamic> tarikJson({
  String uuid = 'tarik-1',
  String status = 'Menunggu',
  String? note,
}) => {
  'uuid': uuid,
  'nominal_tarik': 500000,
  'biaya_admin': 20000,
  'status': status,
  'keterangan': note,
  'created_at': '2026-11-20 10:00:00',
  'jenis_simpanan': jenisJson('j-suk', 'Simpanan Sukarela', 'Sukarela'),
  'user': {'nama_bank': 'Bank Mandiri', 'no_rekening': '1420019283741'},
};

Map<String, dynamic> setoranJson({
  String uuid = 'setor-1',
  String status = 'Menunggu',
  bool active = true,
}) => {
  'uuid': uuid,
  'nominal_per_bulan': 200000,
  'status': status,
  'is_active': active,
  'keterangan': 'Untuk lebaran',
  'dokumen': [
    {'nama_file': 'a.jpg'},
  ],
  'created_at': '2026-11-21 09:00:00',
  'jenis_simpanan': jenisJson('j-suk', 'Simpanan Sukarela', 'Sukarela'),
};

http.Response _ok(Object? data, {Map<String, dynamic>? meta, int code = 200}) =>
    jsonResponse(code, {'success': true, 'data': data, 'meta': meta});

http.Response _fail(int code, String message) => jsonResponse(code, {
  'success': false,
  'error': {'code': 'X', 'message': message},
});

/// Server palsu: handler per "METHOD path"; mencatat semua request.
class _Server {
  _Server([Map<String, http.Response Function(http.Request)>? routes]) {
    this.routes.addAll(routes ?? {});
  }

  final routes = <String, http.Response Function(http.Request)>{};
  final requests = <http.Request>[];

  List<http.Request> of(String method) => [
    for (final r in requests)
      if (r.method == method) r,
  ];

  Future<http.Response> call(http.Request req) async {
    requests.add(req);
    final key = '${req.method} ${req.url.path.replaceFirst('/api/v1', '')}';
    final handler = routes[key];
    return handler == null
        ? _fail(404, 'tidak ada rute tes: $key')
        : handler(req);
  }
}

_Server _tarikServer({
  List<Map<String, dynamic>>? saldo,
  List<Map<String, dynamic>>? jenis,
  Map<String, dynamic>? profile,
}) => _Server({
  'GET /simpanan/saldo': (_) =>
      _ok(saldo ?? [saldoRow('Simpanan Sukarela', 'Sukarela', 1000000)]),
  'GET /jenis-simpanan': (_) =>
      _ok(jenis ?? [jenisJson('j-suk', 'Simpanan Sukarela', 'Sukarela')]),
  'GET /users/me': (_) => _ok(
    profile ?? {'nama_bank': 'Bank Mandiri', 'no_rekening': '1420019283741'},
  ),
  'POST /pengajuan-tarik-simpanan': (_) => _ok(tarikJson(), code: 201),
});

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });
  tearDown(Get.reset);

  group('Model', () {
    test('JenisSimpanan: aturan bulan dibaca, nilai ngawur dibuang', () {
      final j = JenisSimpanan.fromJson(
        jenisJson(
          '1',
          'Qurban',
          'Khusus',
          anytime: false,
          months: '1, 6,13,x,0',
        ),
      );
      expect(j.bulanTarik, [1, 6]);
      expect(j.canWithdrawIn(6), isTrue);
      expect(j.canWithdrawIn(7), isFalse);
      expect(j.withdrawRule, 'Hanya bisa ditarik pada bulan Januari, Juni.');
      expect(j.label, 'Qurban (Khusus)');
    });

    test('JenisSimpanan: tanpa jadwal → tidak bisa ditarik; bebas → null', () {
      final locked = JenisSimpanan.fromJson(
        jenisJson('1', 'X', 'Khusus', anytime: false),
      );
      expect(locked.canWithdrawIn(1), isFalse);
      expect(locked.withdrawRule, contains('Belum ada jadwal'));
      expect(const JenisSimpanan().canWithdrawIn(1), isTrue);
      expect(const JenisSimpanan().withdrawRule, isNull);
    });

    test('data kosong atau bertipe aneh tidak membuat crash', () {
      for (final json in <Map<String, dynamic>>[
        {},
        {
          'nominal_tarik': 'abc',
          'biaya_admin': [],
          'jenis_simpanan': 'x',
          'user': 5,
          'dokumen': 'bukan daftar',
          'is_active': 'mungkin',
          'created_at': 123,
        },
      ]) {
        expect(PengajuanTarik.fromJson(json).totalDipotong, isNull);
        expect(PengajuanSetoran.fromJson(json).jumlahDokumen, 0);
        expect(JenisSimpanan.fromJson(json).label, isNotEmpty);
      }
    });

    test('PengajuanTarik: total dipotong = nominal + biaya admin', () {
      final t = PengajuanTarik.fromJson(tarikJson());
      expect(t.totalDipotong, 520000);
      expect(t.noRekening, '1420019283741');
    });

    test('PengajuanSetoran: disetujui lalu nonaktif tampil "Dihentikan"', () {
      final s = PengajuanSetoran.fromJson(
        setoranJson(status: 'Disetujui', active: false),
      );
      expect(s.isStopped, isTrue);
      expect(s.statusLabel, 'Dihentikan');
      expect(s.jumlahDokumen, 1);
    });
  });

  group('sumberTarik', () {
    List<String> uuids(
      List<Map<String, dynamic>> saldo,
      List<Map<String, dynamic>> jenis,
    ) => [
      for (final s in sumberTarik(
        saldo.map(SaldoSimpanan.fromJson).toList(),
        jenis.map(JenisSimpanan.fromJson).toList(),
      ))
        s.jenis.uuid!,
    ];

    test('hanya Sukarela/Khusus bersaldo yang cocok nama + kategori', () {
      expect(
        uuids(
          [
            saldoRow('Pokok', 'Pokok', 100),
            saldoRow('Wajib', 'Wajib', 100),
            saldoRow('Suka', 'Sukarela', 100),
            saldoRow('Qurban', 'Khusus', 0),
            saldoRow('Haji', 'Khusus', 50),
          ],
          [
            jenisJson('p', 'Pokok', 'Pokok'),
            jenisJson('w', 'Wajib', 'Wajib'),
            jenisJson('s', 'Suka', 'Sukarela'),
            jenisJson('q', 'Qurban', 'Khusus'),
            jenisJson('h', 'Haji', 'Khusus'),
          ],
        ),
        ['s', 'h'],
      );
    });

    test('pasangan ganda, tidak ada, atau beda kategori tidak ditawarkan', () {
      final saldo = [saldoRow('Suka', 'Sukarela', 100)];
      expect(
        uuids(saldo, [
          jenisJson('1', 'Suka', 'Sukarela'),
          jenisJson('2', 'Suka', 'Sukarela'),
        ]),
        isEmpty,
      );
      expect(uuids(saldo, [jenisJson('1', 'Lain', 'Sukarela')]), isEmpty);
      expect(uuids(saldo, [jenisJson('1', 'Suka', 'Khusus')]), isEmpty);
      expect(
        uuids(
          [
            {'jenis_simpanan': 'Sukarela', 'saldo': 100}, // tanpa nama
          ],
          [jenisJson('1', 'Suka', 'Sukarela')],
        ),
        isEmpty,
      );
    });
  });

  group('pengajuanProcessSteps', () {
    List<(String, ProcessStepState)> shape(Pengajuan p) => [
      for (final s in pengajuanProcessSteps(p)) (s.title, s.state),
    ];
    const done = ProcessStepState.done;
    const active = ProcessStepState.active;
    const pending = ProcessStepState.pending;
    const failed = ProcessStepState.failed;

    test('tarik: tiap status', () {
      PengajuanTarik t(String s) =>
          PengajuanTarik.fromJson(tarikJson(status: s));
      expect(shape(t('Menunggu')), [
        ('Diajukan', done),
        ('Persetujuan', active),
        ('Transfer ke rekening', pending),
      ]);
      expect(shape(t('Disetujui')), [
        ('Diajukan', done),
        ('Disetujui', done),
        ('Transfer ke rekening', active),
      ]);
      expect(shape(t('Selesai')), [
        ('Diajukan', done),
        ('Disetujui', done),
        ('Selesai', done),
      ]);
      expect(shape(t('Ditolak')), [('Diajukan', done), ('Ditolak', failed)]);
    });

    test('setoran: menunggu, aktif, dihentikan, ditolak', () {
      PengajuanSetoran s(String status, {bool active = true}) =>
          PengajuanSetoran.fromJson(
            setoranJson(status: status, active: active),
          );
      expect(shape(s('Menunggu')).last, ('Setoran aktif', pending));
      expect(shape(s('Disetujui')).last, ('Setoran aktif', active));
      expect(shape(s('Disetujui', active: false)).last, (
        'Setoran dihentikan',
        done,
      ));
      expect(shape(s('Ditolak')).last, ('Ditolak', failed));
    });
  });

  group('DTO', () {
    test('tarik: body JSON', () {
      expect(
        const PengajuanTarikDto(
          jenisUuid: 'j',
          nominal: 500000,
          pin: '123456',
        ).toJson(),
        {'jenis_simpanan_uuid': 'j', 'nominal_tarik': 500000, 'pin': '123456'},
      );
    });

    test('setoran: keterangan kosong tidak dikirim', () {
      const base = PengajuanSetoranDto(
        jenisUuid: 'j',
        nominalPerBulan: 1000,
        pin: '123456',
        keterangan: '   ',
      );
      expect(base.toFields(), {
        'jenis_simpanan_uuid': 'j',
        'nominal_per_bulan': '1000',
        'pin': '123456',
      });
    });
  });

  group('SimpananService', () {
    test('getJenisSimpanan mengambil semua halaman', () async {
      final server = _Server({
        'GET /jenis-simpanan': (r) {
          final page = int.parse(r.url.queryParameters['page']!);
          return _ok(
            [jenisJson('$page', 'N$page', 'Sukarela')],
            meta: {'page': page, 'limit': 100, 'total_page': 2},
          );
        },
      });
      final result = await buildApi(
        storage,
        server.call,
      ).simpanan.getJenisSimpanan();
      expect(result.map((j) => j.uuid), ['1', '2']);
    });

    test('daftar saya: terbaru dulu, status opsional, paginasi', () async {
      final server = _Server({
        'GET /pengajuan-tarik-simpanan/my-tarik': (_) => _ok(
          [tarikJson()],
          meta: {'page': 1, 'limit': 10, 'total_data': 20, 'total_page': 2},
        ),
        'GET /pengajuan-simpanan/my-pengajuan': (_) => _ok([setoranJson()]),
      });
      final service = buildApi(storage, server.call).simpanan;

      final tarik = await service.getTarikSaya(status: 'Menunggu');
      expect(tarik.meta!.hasNext, isTrue);
      expect(server.requests.last.url.queryParameters, {
        'page': '1',
        'limit': '10',
        'status': 'Menunggu',
        'sortBy': 'created_at',
        'sortOrder': 'DESC',
      });
      expect(server.requests.last.headers['Authorization'], 'Bearer t');

      await service.getSetoranSaya();
      expect(
        server.requests.last.url.queryParameters.containsKey('status'),
        isFalse,
      );
    });

    test('detail dan batal memakai uuid pada path yang benar', () async {
      final server = _Server({
        'GET /pengajuan-tarik-simpanan/a': (_) => _ok(tarikJson()),
        'DELETE /pengajuan-tarik-simpanan/a': (_) => _ok(null),
        'GET /pengajuan-simpanan/b': (_) => _ok(setoranJson()),
        'DELETE /pengajuan-simpanan/b': (_) => _ok(null),
      });
      final service = buildApi(storage, server.call).simpanan;
      await service.getTarikDetail('a');
      await service.batalkanTarik('a');
      await service.getSetoranDetail('b');
      await service.batalkanSetoran('b');
      expect(server.requests, hasLength(4));
    });

    test('galat server dilempar sebagai ApiException', () async {
      for (final code in [400, 403, 404, 500]) {
        final server = _Server({
          'POST /pengajuan-tarik-simpanan': (_) => _fail(code, 'pesan $code'),
        });
        await expectLater(
          buildApi(storage, server.call).simpanan.submitTarik(
            const PengajuanTarikDto(jenisUuid: 'j', nominal: 1, pin: '123456'),
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'pesan',
              'pesan $code',
            ),
          ),
        );
      }
    });

    test('tanpa koneksi → ApiException berbahasa Indonesia', () async {
      final api = buildApi(
        storage,
        (_) async => throw http.ClientException('putus'),
      );
      await expectLater(
        api.simpanan.getTarikSaya(),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'NO_CONNECTION'),
        ),
      );
    });
  });

  /// Aplikasi tes dengan halaman form sebagai rute di atas halaman awal.
  Future<void> openOn(
    WidgetTester tester,
    String route,
    Widget Function() page, {
    Size size = const Size(400, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/awal',
        getPages: [
          GetPage(name: '/awal', page: () => const Scaffold()),
          GetPage(name: route, page: page),
          for (final stub in [
            AppRoutes.pengajuanDetail,
            AppRoutes.tarikDana,
            AppRoutes.setoranRutin,
            AppRoutes.transactionPin,
          ])
            if (stub != route)
              GetPage(
                name: stub,
                page: () =>
                    Scaffold(body: Text('TUJUAN ${Get.arguments.runtimeType}')),
              ),
        ],
      ),
    );
    Get.toNamed(route);
    await tester.pumpAndSettle();
  }

  group('TarikDanaController', () {
    TarikDanaController build(_Server server, {int month = 11}) {
      final api = buildApi(storage, server.call);
      return TarikDanaController(
        service: api.simpanan,
        session: api.sessionService(),
        now: () => DateTime(2026, month, 15),
      );
    }

    test('memuat sumber dan memilih yang bisa ditarik bulan ini', () async {
      final c = build(
        _tarikServer(
          saldo: [
            saldoRow('Qurban', 'Khusus', 900000),
            saldoRow('Suka', 'Sukarela', 100000),
          ],
          jenis: [
            jenisJson('q', 'Qurban', 'Khusus', anytime: false, months: '6'),
            jenisJson('s', 'Suka', 'Sukarela'),
          ],
        ),
      );
      await c.load();
      expect(c.sources, hasLength(2));
      expect(c.selected.value!.jenis.uuid, 's');
      expect(c.accountLabel, 'Bank Mandiri •••• 3741');
    });

    test('profil gagal dimuat → galat, bukan form', () async {
      final server = _tarikServer()
        ..routes['GET /users/me'] = (_) => _fail(500, 'Profil gagal');
      final c = build(server);
      await c.load();
      expect(c.error.value, 'Profil gagal');
      expect(c.sources, isEmpty);
    });

    test('saldo gagal dimuat → pesan server', () async {
      final server = _tarikServer()
        ..routes['GET /simpanan/saldo'] = (_) => _fail(500, 'Saldo gagal');
      final c = build(server);
      await c.load();
      expect(c.error.value, 'Saldo gagal');
      expect(c.isLoading.value, isFalse);
    });

    test('batas nominal: biaya admin ikut dihitung', () async {
      final c = build(_tarikServer()); // saldo 1.000.000
      await c.load();

      for (final text in ['', '0']) {
        c.onAmountChanged(text);
        expect(c.validateAmount(), isFalse);
        expect(c.amountError.value, 'Isi nominal penarikan.');
      }

      c.onAmountChanged('980.000'); // pas: 980.000 + 20.000
      expect(c.validateAmount(), isTrue);
      expect(c.totalDipotong, 1000000);

      c.onAmountChanged('980.001');
      expect(c.validateAmount(), isFalse);
      expect(c.amountError.value, contains('Rp. 980.000'));
    });

    test('saldo lebih kecil dari biaya admin', () async {
      final c = build(
        _tarikServer(saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', 15000)]),
      );
      await c.load();
      c.onAmountChanged('1');
      expect(c.validateAmount(), isFalse);
      expect(c.amountError.value, contains('biaya admin'));
    });

    test('di luar bulan penarikan → ditolak dengan aturannya', () async {
      final c = build(
        _tarikServer(
          jenis: [
            jenisJson(
              'j-suk',
              'Simpanan Sukarela',
              'Sukarela',
              anytime: false,
              months: '6',
            ),
          ],
        ),
      );
      await c.load();
      c.onAmountChanged('1000');
      expect(c.canWithdrawNow, isFalse);
      expect(c.validateAmount(), isFalse);
      expect(c.amountError.value, contains('Juni'));
    });

    testWidgets('nominal atau PIN tidak sah → tidak ada POST', (tester) async {
      final server = _tarikServer();
      final c = build(server);
      await c.load();

      c.pinC.text = '123456';
      await c.submit(); // nominal kosong
      c.onAmountChanged('500000');
      c.pinC.text = '123';
      await c.submit();

      expect(server.of('POST'), isEmpty);
      expect(c.pinError.value, 'PIN harus 6 digit angka.');
    });

    testWidgets('sukses dari lembar → satu POST, ke detail pengajuan', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final server = _tarikServer();
      final c = Get.put(build(server));
      await openOn(tester, AppRoutes.tarikDana, () => const TarikDanaView());

      await tester.enterText(find.byType(TextField).first, '500000');
      await tester.pump();
      expect(find.text('Rp. 520.000'), findsOneWidget);

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi penarikan'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.ensureVisible(find.text('Ajukan Penarikan'));
      await tester.tap(find.text('Ajukan Penarikan'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(jsonDecode(server.of('POST').single.body), {
        'jenis_simpanan_uuid': 'j-suk',
        'nominal_tarik': 500000,
        'pin': '123456',
      });
      expect(find.text('TUJUAN PengajuanTarik'), findsOneWidget);
      expect(find.text('Konfirmasi penarikan'), findsNothing);
      expect(toasts.messages.single, contains('Pengajuan tarik terkirim'));
      expect(c.pinC.text, isEmpty);
      await toasts.settle(tester);
    });

    testWidgets('PIN salah → galat di kolom PIN, hanya satu request', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final server = _tarikServer()
        ..routes['POST /pengajuan-tarik-simpanan'] = (_) =>
            _fail(401, 'PIN yang dimasukkan salah.');
      final c = build(server);
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
      await c.load();
      c.onAmountChanged('500000');
      c.pinC.text = '000000';

      await c.submit();
      await tester.pump(const Duration(seconds: 1));

      expect(c.pinError.value, 'PIN yang dimasukkan salah.');
      expect(c.pinC.text, isEmpty);
      expect(server.of('POST'), hasLength(1));
      await toasts.settle(tester);
    });
  });

  group('TarikDanaView', () {
    Future<void> show(
      WidgetTester tester,
      _Server server, {
      Size size = const Size(320, 640),
    }) async {
      final api = buildApi(storage, server.call);
      Get.put(
        TarikDanaController(
          service: api.simpanan,
          session: api.sessionService(),
          now: () => DateTime(2026, 11, 15),
        ),
      );
      await openOn(
        tester,
        AppRoutes.tarikDana,
        () => const TarikDanaView(),
        size: size,
      );
    }

    testWidgets('biaya dan rekening tampil sebelum diisi; tanpa overflow', (
      tester,
    ) async {
      await show(tester, _tarikServer());
      expect(find.text('Rp. 20.000'), findsOneWidget);
      expect(find.text('Saldo Rp. 1.000.000'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tanpa rekening → penjelasan, tombol tidak ada', (
      tester,
    ) async {
      await show(tester, _tarikServer(profile: {'no_rekening': null}));
      expect(find.text('Rekening belum terdaftar'), findsOneWidget);
      expect(find.text('Lanjutkan'), findsNothing);
    });

    testWidgets('tanpa simpanan yang bisa ditarik → keadaan kosong', (
      tester,
    ) async {
      await show(tester, _tarikServer(saldo: []));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Lanjutkan'), findsNothing);
    });
  });

  group('SetoranRutinController', () {
    _Server server() => _Server({
      'GET /jenis-simpanan': (_) => _ok([
        jenisJson('p', 'Pokok', 'Pokok'),
        jenisJson('s', 'Suka', 'Sukarela'),
        jenisJson('x', 'Lama', 'Sukarela', active: false),
        jenisJson('k', 'Qurban', 'Khusus'),
      ]),
      'POST /pengajuan-simpanan': (_) => _ok(setoranJson(), code: 201),
    });

    test('hanya jenis Sukarela/Khusus yang aktif', () async {
      final c = SetoranRutinController(
        service: buildApi(storage, server().call).simpanan,
      );
      await c.load();
      expect(c.options.map((j) => j.uuid), ['s', 'k']);
      expect(c.selected.value!.uuid, 's');
    });

    testWidgets('nominal kosong → tidak ada POST', (tester) async {
      final s = server();
      final c = SetoranRutinController(
        service: buildApi(storage, s.call).simpanan,
      );
      await c.load();
      c.pinC.text = '123456';
      await c.submit();
      expect(s.of('POST'), isEmpty);
      expect(c.amountError.value, isNotNull);
    });

    testWidgets('sukses: multipart dengan foto, ke detail', (tester) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final s = server();
      final c = Get.put(
        SetoranRutinController(
          service: buildApi(storage, s.call).simpanan,
          pickImage: (_) async => PickedImage(
            bytes: base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWMjWwAAAABJRU5ErkJggg==',
            ),
            filename: 'bukti.png',
          ),
        ),
      );
      await openOn(
        tester,
        AppRoutes.setoranRutin,
        () => const SetoranRutinView(),
      );
      c.amountC.text = '200.000';
      c.onAmountChanged('200.000');
      c.noteC.text = 'Lebaran';
      await c.addPhoto(ImageSource.gallery);
      c.pinC.text = '123456';

      await c.submit();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final body = utf8.decode(
        s.of('POST').single.bodyBytes,
        allowMalformed: true,
      );
      expect(body, contains('name="jenis_simpanan_uuid"'));
      expect(body, contains('200000'));
      expect(body, contains('Lebaran'));
      expect(body, contains('name="dokumen"; filename="bukti.png"'));
      expect(find.text('TUJUAN PengajuanSetoran'), findsOneWidget);
      await toasts.settle(tester);
    });
  });

  group('PengajuanSayaController', () {
    _Server server() => _Server({
      'GET /pengajuan-tarik-simpanan/my-tarik': (r) {
        final page = int.parse(r.url.queryParameters['page']!);
        return _ok(
          [tarikJson(uuid: 't$page')],
          meta: {'page': page, 'limit': 10, 'total_page': 2},
        );
      },
      'GET /pengajuan-simpanan/my-pengajuan': (_) => _ok([setoranJson()]),
    });

    test('muat, muat lagi, dan ganti jenis mereset filter', () async {
      final s = server();
      final c = PengajuanSayaController(
        service: buildApi(storage, s.call).simpanan,
      );
      await c.load();
      expect(c.hasMore.value, isTrue);
      await c.loadMore();
      expect(c.items.map((i) => i.uuid), ['t1', 't2']);
      expect(c.hasMore.value, isFalse);

      c.status.value = 'Selesai';
      c.setKind(JenisPengajuan.setoran);
      await Future<void>.delayed(Duration.zero);
      expect(c.status.value, isNull);
      expect(s.requests.last.url.path, endsWith('/my-pengajuan'));
      expect(
        s.requests.last.url.queryParameters.containsKey('status'),
        isFalse,
      );
    });

    test('filter status dikirim ke server', () async {
      final s = server();
      final c = PengajuanSayaController(
        service: buildApi(storage, s.call).simpanan,
      );
      c.setStatus('Ditolak');
      await Future<void>.delayed(Duration.zero);
      expect(s.requests.last.url.queryParameters['status'], 'Ditolak');
    });

    test('gagal memuat → pesan galat', () async {
      final c = PengajuanSayaController(
        service: buildApi(storage, (_) async => _fail(500, 'Rusak')).simpanan,
      );
      await c.load();
      expect(c.error.value, 'Rusak');
    });

    testWidgets('keadaan kosong menawarkan aksi sesuai jenis', (tester) async {
      final api = buildApi(storage, (_) async => _ok([]));
      Get.put(PengajuanSayaController(service: api.simpanan));
      await openOn(
        tester,
        AppRoutes.pengajuanSaya,
        () => const PengajuanSayaView(),
        size: const Size(320, 640),
      );
      expect(find.text('Belum ada pengajuan penarikan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Tarik dana'));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, AppRoutes.tarikDana);
    });
  });

  group('PengajuanDetailController: aksi batal', () {
    PengajuanDetailController of(Pengajuan p) => PengajuanDetailController(
      service: buildApi(storage, (_) async => _ok(null)).simpanan,
      initial: p,
    );

    test('hanya yang menunggu, atau setoran aktif, yang bisa dibatalkan', () {
      String? label(Pengajuan p) => of(p).cancelAction?.label;
      PengajuanTarik t(String s) =>
          PengajuanTarik.fromJson(tarikJson(status: s));
      PengajuanSetoran s(String st, {bool active = true}) =>
          PengajuanSetoran.fromJson(setoranJson(status: st, active: active));

      expect(label(t('Menunggu')), 'Batalkan pengajuan');
      for (final status in ['Disetujui', 'Selesai', 'Ditolak']) {
        expect(label(t(status)), isNull, reason: status);
      }
      expect(label(s('Menunggu')), 'Batalkan pengajuan');
      expect(label(s('Disetujui')), 'Hentikan setoran');
      expect(label(s('Disetujui', active: false)), isNull);
      expect(label(s('Ditolak')), isNull);
      expect(label(const PengajuanTarik(status: 'Menunggu')), isNull);
    });
  });

  group('PengajuanDetailView', () {
    late ToastRecorder toasts;
    setUp(() => toasts = ToastRecorder());
    tearDown(() => toasts.dispose());

    Future<void> show(
      WidgetTester tester,
      _Server server,
      Pengajuan initial,
    ) async {
      Get.put(
        PengajuanDetailController(
          service: buildApi(storage, server.call).simpanan,
          initial: initial,
        ),
      );
      await openOn(
        tester,
        AppRoutes.pengajuanDetail,
        () => const PengajuanDetailView(),
        size: const Size(320, 1400),
      );
    }

    _Server tarikDetail() => _Server({
      'GET /pengajuan-tarik-simpanan/tarik-1': (_) => _ok(tarikJson()),
      'DELETE /pengajuan-tarik-simpanan/tarik-1': (_) => _ok(null),
    });

    testWidgets('proses dan rincian tampil tanpa overflow', (tester) async {
      await show(tester, tarikDetail(), PengajuanTarik.fromJson(tarikJson()));
      expect(find.byType(ProcessTracker), findsOneWidget);
      expect(find.text('Rp. 520.000'), findsOneWidget);
      expect(find.text('Bank Mandiri · 1420019283741'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('konfirmasi "Kembali" → tidak ada DELETE', (tester) async {
      final server = tarikDetail();
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      expect(find.text('Batalkan pengajuan?'), findsOneWidget);
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(server.of('DELETE'), isEmpty);
    });

    testWidgets('konfirmasi batal → DELETE, kembali, toast', (tester) async {
      final server = tarikDetail();
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batalkan pengajuan').last);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(server.of('DELETE'), hasLength(1));
      expect(Get.currentRoute, '/awal');
      expect(toasts.messages.single, contains('Pengajuan dibatalkan'));
      await toasts.settle(tester);
    });

    testWidgets('server menolak batal → status disegarkan', (tester) async {
      var status = 'Menunggu';
      final server = _Server({
        'GET /pengajuan-tarik-simpanan/tarik-1': (_) =>
            _ok(tarikJson(status: status)),
        'DELETE /pengajuan-tarik-simpanan/tarik-1': (_) {
          status = 'Disetujui';
          return _fail(400, 'Sudah disetujui');
        },
      });
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batalkan pengajuan').last);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.pengajuanDetail);
      expect(find.text('Batalkan pengajuan'), findsNothing);
      expect(toasts.messages.single, contains('Sudah disetujui'));
      await toasts.settle(tester);
    });

    testWidgets('setoran aktif: dialog menjelaskan akibat menghentikan', (
      tester,
    ) async {
      final json = setoranJson(status: 'Disetujui');
      final server = _Server({
        'GET /pengajuan-simpanan/setor-1': (_) => _ok(json),
      });
      await show(tester, server, PengajuanSetoran.fromJson(json));
      await tester.tap(find.text('Hentikan setoran'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saldo yang sudah'), findsOneWidget);
    });
  });
}
