import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:koperasi/app/core/components/amount_field.dart';
import 'package:koperasi/app/core/components/choice_card.dart';
import 'package:koperasi/app/core/components/detail_section.dart';
import 'package:koperasi/app/core/components/empty_state.dart';
import 'package:koperasi/app/core/components/process_tracker.dart';
import 'package:koperasi/app/core/components/segmented_switch.dart';
import 'package:koperasi/app/core/components/status_badge.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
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
import 'package:koperasi/app/modules/simpanan/utils/pengajuan_display.dart';
import 'package:koperasi/app/modules/simpanan/utils/pengajuan_process.dart';
import 'package:koperasi/app/modules/simpanan/utils/sumber_tarik.dart';
import 'package:koperasi/app/modules/simpanan/views/pengajuan_detail_view.dart';
import 'package:koperasi/app/modules/simpanan/views/pengajuan_saya_view.dart';
import 'package:koperasi/app/modules/simpanan/views/setoran_rutin_view.dart';
import 'package:koperasi/app/modules/simpanan/views/tarik_dana_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/pin_keypad.dart';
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

    test('namaBulan: 1–12 bahasa Indonesia, di luar itu "-"', () {
      expect(JenisSimpanan.namaBulan(1), 'Januari');
      expect(JenisSimpanan.namaBulan(12), 'Desember');
      expect(JenisSimpanan.namaBulan(0), '-');
      expect(JenisSimpanan.namaBulan(13), '-');
    });

    group('SumberTarik.aturan', () {
      SumberTarik sumber({bool? anytime, String? months}) => SumberTarik(
        jenis: JenisSimpanan.fromJson({
          ...jenisJson('x', 'Qurban', 'Khusus', months: months),
          'bisa_ditarik_kapan_saja': anytime,
        }),
        saldo: 100000,
      );

      test('bisa kapan saja: boleh di bulan mana pun, tanpa daftar bulan', () {
        final a = sumber(anytime: true).aturan(11);
        expect(a.kapanSaja, isTrue);
        expect(a.bolehBulanIni, isTrue);
        expect(a.judul, 'Bisa ditarik kapan saja');
        expect(a.bulan, isNull);
        expect(a.status, 'Bulan ini (November) bisa ditarik.');
      });

      test('server tidak mengirim aturan (null) → dianggap bebas', () {
        final a = sumber().aturan(3);
        expect(a.kapanSaja, isTrue);
        expect(a.bolehBulanIni, isTrue);
      });

      test('bulan tertentu, bulan ini termasuk → boleh, daftar urut', () {
        final a = sumber(anytime: false, months: '12,6,1').aturan(6);
        expect(a.kapanSaja, isFalse);
        expect(a.bolehBulanIni, isTrue);
        expect(a.judul, 'Hanya bulan tertentu');
        expect(a.bulan, 'Januari, Juni, Desember');
        expect(a.status, 'Bulan ini (Juni) bisa ditarik.');
      });

      test('bulan tertentu, bulan ini tidak termasuk → jadwal berikutnya', () {
        final a = sumber(anytime: false, months: '1,6,12').aturan(8);
        expect(a.bolehBulanIni, isFalse);
        expect(
          a.status,
          'Bulan ini (Agustus) belum bisa ditarik. '
          'Jadwal berikutnya: Desember.',
        );
      });

      test('jadwal berikutnya melewati pergantian tahun', () {
        final a = sumber(anytime: false, months: '1,6').aturan(11);
        expect(a.bolehBulanIni, isFalse);
        expect(a.status, contains('Jadwal berikutnya: Januari.'));
      });

      test('tepat di bulan jadwal: boleh; sebulan sebelumnya: belum', () {
        final s = sumber(anytime: false, months: '6');
        expect(s.aturan(6).bolehBulanIni, isTrue);
        expect(s.aturan(5).bolehBulanIni, isFalse);
        expect(s.aturan(7).bolehBulanIni, isFalse);
        expect(s.aturan(7).status, contains('Jadwal berikutnya: Juni.'));
      });

      test('tidak bebas dan tanpa jadwal → belum bisa, tanpa daftar bulan', () {
        final a = sumber(anytime: false).aturan(6);
        expect(a.bolehBulanIni, isFalse);
        expect(a.judul, 'Belum ada jadwal penarikan');
        expect(a.bulan, isNull);
        expect(a.status, contains('Hubungi koperasi'));
      });

      test('aturan tidak mengubah daftar bulan milik jenis', () {
        final s = sumber(anytime: false, months: '12,6');
        s.aturan(1);
        expect(s.jenis.bulanTarik, [12, 6]);
      });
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
          pinEntryPage(),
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

    test(
      'maxAmount = saldo − biaya admin; nominal cepat di bawah batas',
      () async {
        final c = build(_tarikServer()); // saldo 1.000.000
        expect(c.maxAmount, 0); // belum ada pilihan
        await c.load();
        expect(c.maxAmount, 980000);
        expect(c.quickAmounts, [100000, 250000, 500000]);
      },
    );

    test(
      'nominal cepat yang tidak muat atau sama dengan batas disembunyikan',
      () async {
        // saldo 270.000 → batas 250.000: 250.000 diwakili badge "Semua".
        final c = build(
          _tarikServer(
            saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', 270000)],
          ),
        );
        await c.load();
        expect(c.maxAmount, 250000);
        expect(c.quickAmounts, [100000]);
      },
    );

    test('saldo ≤ biaya admin → batas 0, tanpa nominal cepat', () async {
      for (final saldo in [20000, 15000]) {
        final c = build(
          _tarikServer(
            saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', saldo)],
          ),
        );
        await c.load();
        expect(c.maxAmount, 0, reason: 'saldo $saldo');
        expect(c.quickAmounts, isEmpty);
      }
    });

    test(
      'sisaSaldo: kosong sebelum diisi, dihitung, kosong bila melebihi',
      () async {
        final c = build(_tarikServer()); // saldo 1.000.000
        await c.load();
        expect(c.sisaSaldo, isNull);

        c.onAmountChanged('500.000');
        expect(c.sisaSaldo, 480000);

        c.onAmountChanged('980.000'); // pas habis
        expect(c.sisaSaldo, 0);

        c.onAmountChanged('980.001'); // melebihi: tidak ditampilkan negatif
        expect(c.sisaSaldo, isNull);
      },
    );

    test(
      'select: berganti sumber, galat dibersihkan, nominal dipertahankan',
      () async {
        final c = build(
          _tarikServer(
            saldo: [
              saldoRow('Qurban', 'Khusus', 900000),
              saldoRow('Suka', 'Sukarela', 100000),
            ],
            jenis: [
              jenisJson('q', 'Qurban', 'Khusus'),
              jenisJson('s', 'Suka', 'Sukarela'),
            ],
          ),
        );
        await c.load();
        expect(c.selected.value!.jenis.uuid, 'q');
        c.onAmountChanged('500.000');
        expect(c.validateAmount(), isTrue);
        expect(c.maxAmount, 880000);

        c.onAmountChanged('90.000');
        final suka = c.sources.firstWhere((x) => x.jenis.uuid == 's');
        c.amountError.value = 'galat lama';
        c.select(suka);
        expect(c.selected.value, suka);
        expect(c.amountError.value, isNull);
        expect(c.amount.value, 90000);
        expect(c.maxAmount, 80000); // batas ikut sumber baru
        expect(c.validateAmount(), isFalse);
        expect(c.amountError.value, contains('Rp. 80.000'));
      },
    );

    test('aturan mengikuti pilihan dan bulan sekarang', () async {
      final server = _tarikServer(
        saldo: [
          saldoRow('Qurban', 'Khusus', 900000),
          saldoRow('Suka', 'Sukarela', 100000),
        ],
        jenis: [
          jenisJson('q', 'Qurban', 'Khusus', anytime: false, months: '6'),
          jenisJson('s', 'Suka', 'Sukarela'),
        ],
      );
      final c = build(server, month: 11);
      expect(c.aturan, isNull); // belum ada pilihan
      await c.load();

      expect(c.selected.value!.jenis.uuid, 's'); // yang bisa ditarik bulan ini
      expect(c.aturan!.kapanSaja, isTrue);

      c.select(c.sources.firstWhere((x) => x.jenis.uuid == 'q'));
      expect(c.aturan!.bolehBulanIni, isFalse);
      expect(c.aturan!.bulan, 'Juni');
      expect(c.canWithdrawNow, isFalse);

      // Bulan Juni: simpanan yang sama sudah boleh.
      final juni = build(server, month: 6);
      await juni.load();
      juni.select(juni.sources.firstWhere((x) => x.jenis.uuid == 'q'));
      expect(juni.aturan!.bolehBulanIni, isTrue);
      expect(juni.canWithdrawNow, isTrue);
    });

    testWidgets('nominal tidak sah → layar PIN tidak dibuka, tidak ada POST', (
      tester,
    ) async {
      final server = _tarikServer();
      final c = build(server);
      await c.load();

      await c.confirm(); // nominal kosong
      expect(c.amountError.value, isNotNull);
      expect(server.of('POST'), isEmpty);
    });

    testWidgets('sukses: lembar → layar PIN → satu POST, ke detail pengajuan', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final server = _tarikServer();
      Get.put(build(server));
      await openOn(tester, AppRoutes.tarikDana, () => const TarikDanaView());

      await tester.enterText(find.byType(TextField).first, '500000');
      await tester.pump();
      expect(find.text('Rp. 520.000'), findsOneWidget);

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi penarikan'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget); // tidak ada kolom PIN

      await tester.ensureVisible(sheetButton('Lanjutkan'));
      await tester.tap(sheetButton('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(pinScreen, findsOneWidget);
      expect(find.text('Tarik dana Rp. 500.000'), findsOneWidget);

      await enterPin(tester, '123456');

      expect(jsonDecode(server.of('POST').single.body), {
        'jenis_simpanan_uuid': 'j-suk',
        'nominal_tarik': 500000,
        'pin': '123456',
      });
      expect(find.text('TUJUAN PengajuanTarik'), findsOneWidget);
      expect(find.text('Konfirmasi penarikan'), findsNothing);
      expect(toasts.messages.single, contains('Pengajuan tarik terkirim'));
      await toasts.settle(tester);
    });

    testWidgets('batal di layar PIN → kembali ke lembar, tanpa POST', (
      tester,
    ) async {
      final server = _tarikServer();
      Get.put(build(server));
      await openOn(tester, AppRoutes.tarikDana, () => const TarikDanaView());
      await tester.enterText(find.byType(TextField).first, '500000');
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(sheetButton('Lanjutkan'));
      await tester.tap(sheetButton('Lanjutkan'));
      await tester.pumpAndSettle();

      await cancelPin(tester);
      expect(pinScreen, findsNothing);
      expect(find.text('Konfirmasi penarikan'), findsOneWidget);
      expect(server.of('POST'), isEmpty);
    });

    test(
      'submitWithPin: galat server diteruskan ke layar PIN, satu request',
      () async {
        final server = _tarikServer()
          ..routes['POST /pengajuan-tarik-simpanan'] = (_) =>
              _fail(401, 'PIN yang dimasukkan salah.');
        final c = build(server);
        await c.load();
        c.onAmountChanged('500000');

        await expectLater(
          c.submitWithPin('000000'),
          throwsA(
            isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
          ),
        );
        expect(server.of('POST'), hasLength(1));
      },
    );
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

    testWidgets('saldo tampil besar di luar kartu pilihan', (tester) async {
      await show(tester, _tarikServer(), size: const Size(400, 1400));

      final saldo = find.text('Rp. 1.000.000');
      expect(saldo, findsOneWidget);
      // Tidak di dalam kartu pilihan (tulisannya kecil di sana).
      expect(
        find.descendant(of: find.byType(ChoiceCard), matching: saldo),
        findsNothing,
      );
      expect(
        tester.widget<Text>(saldo).style!.fontSize,
        greaterThanOrEqualTo(24),
      );
      expect(find.text('Saldo tersedia'), findsOneWidget);
    });

    testWidgets('sumber berupa kartu pilihan (bukan dropdown)', (tester) async {
      await show(
        tester,
        _tarikServer(
          saldo: [
            saldoRow('Qurban', 'Khusus', 900000),
            saldoRow('Suka', 'Sukarela', 100000),
          ],
          jenis: [
            jenisJson('q', 'Qurban', 'Khusus'),
            jenisJson('s', 'Suka', 'Sukarela'),
          ],
        ),
        size: const Size(400, 1400),
      );
      expect(find.byType(ChoiceCard), findsNWidgets(2));
      expect(find.byType(DropdownButton<String>), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    });

    testWidgets('memilih simpanan lain mengganti saldo dan aturan bulan', (
      tester,
    ) async {
      await show(
        tester,
        _tarikServer(
          saldo: [
            saldoRow('Qurban', 'Khusus', 900000),
            saldoRow('Suka', 'Sukarela', 100000),
          ],
          jenis: [
            jenisJson('q', 'Qurban', 'Khusus', anytime: false, months: '1,6'),
            jenisJson('s', 'Suka', 'Sukarela'),
          ],
        ),
        size: const Size(400, 1400),
      );
      // Bulan November: yang bebas terpilih lebih dulu.
      expect(find.text('Rp. 100.000'), findsOneWidget);
      expect(find.text('Bisa ditarik kapan saja'), findsOneWidget);
      expect(find.text('Bulan ini (November) bisa ditarik.'), findsOneWidget);
      expect(
        find.text('Maksimal Rp. 80.000 (biaya admin ikut dipotong)'),
        findsOneWidget,
      );

      await tester.tap(find.text('Qurban'));
      await tester.pumpAndSettle();

      expect(find.text('Rp. 900.000'), findsOneWidget);
      expect(find.text('Hanya bulan tertentu'), findsOneWidget);
      expect(find.text('Januari, Juni'), findsOneWidget);
      expect(
        find.text(
          'Bulan ini (November) belum bisa ditarik. '
          'Jadwal berikutnya: Januari.',
        ),
        findsOneWidget,
      );
      expect(find.text('Bisa ditarik kapan saja'), findsNothing);
    });

    testWidgets('bulan belum boleh → panel oranye dan Lanjutkan nonaktif', (
      tester,
    ) async {
      await show(
        tester,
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
        size: const Size(400, 1400),
      );
      final panel = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Hanya bulan tertentu'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (panel.decoration as BoxDecoration).color,
        BadgeTone.warning.background,
      );
      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Lanjutkan'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('bulan boleh → panel hijau dan Lanjutkan aktif', (
      tester,
    ) async {
      await show(tester, _tarikServer(), size: const Size(400, 1400));
      final panel = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Bisa ditarik kapan saja'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (panel.decoration as BoxDecoration).color,
        BadgeTone.success.background,
      );
      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Lanjutkan'),
      );
      expect(button.onPressed, isNotNull);
    });

    testWidgets(
      'rincian: biaya dan rekening tampil sebelum diisi, lalu ikut nominal',
      (tester) async {
        await show(tester, _tarikServer(), size: const Size(400, 1400));
        // Sebelum diisi: biaya ada, angka yang bergantung nominal belum.
        expect(find.text('Rp. 20.000'), findsOneWidget);
        expect(find.text('Bank Mandiri •••• 3741'), findsOneWidget);
        expect(find.text('Dikirim ke rekening Anda'), findsOneWidget);
        expect(find.text('-'), findsNWidgets(2)); // dipotong + sisa saldo

        await tester.enterText(find.byType(TextField), '500000');
        await tester.pump();
        expect(find.text('Rp. 520.000'), findsOneWidget); // dipotong
        expect(find.text('Rp. 480.000'), findsOneWidget); // sisa saldo
        expect(find.text('-'), findsNothing);
      },
    );

    testWidgets(
      'badge "Semua" mengisi batas maksimal; badge lain mengisi nominalnya',
      (tester) async {
        await show(tester, _tarikServer(), size: const Size(400, 1400));
        expect(
          find.text('Maksimal Rp. 980.000 (biaya admin ikut dipotong)'),
          findsOneWidget,
        );
        for (final label in ['100.000', '250.000', '500.000', 'Semua']) {
          expect(find.text(label), findsOneWidget, reason: label);
        }

        await tester.tap(find.text('250.000'));
        await tester.pump();
        expect(find.text('Rp. 270.000'), findsOneWidget);

        await tester.tap(find.text('Semua'));
        await tester.pump();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '980.000',
        );
        expect(
          find.text('Rp. 1.000.000'),
          findsNWidgets(2),
        ); // saldo + dipotong
        expect(find.text('Rp. 0'), findsOneWidget); // sisa saldo habis
      },
    );

    testWidgets('saldo kecil: badge yang melebihi batas tidak tampil', (
      tester,
    ) async {
      await show(
        tester,
        _tarikServer(
          saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', 270000)],
        ),
        size: const Size(400, 1400),
      );
      expect(find.text('100.000'), findsOneWidget);
      expect(find.text('250.000'), findsNothing); // = batas → diwakili "Semua"
      expect(find.text('500.000'), findsNothing);
      expect(find.text('Semua'), findsOneWidget);
    });

    testWidgets(
      'saldo tak cukup untuk biaya admin → pesan, tanpa badge "Semua"',
      (tester) async {
        await show(
          tester,
          _tarikServer(
            saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', 15000)],
          ),
          size: const Size(400, 1400),
        );
        expect(
          find.text('Saldo belum cukup untuk membayar biaya admin.'),
          findsOneWidget,
        );
        expect(find.text('Semua'), findsNothing);
        expect(find.byType(AmountField), findsOneWidget);
      },
    );

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(
        tester,
        _tarikServer(
          saldo: [saldoRow('Simpanan Sukarela', 'Sukarela', 1234567890)],
          jenis: [
            jenisJson(
              'j-suk',
              'Simpanan Sukarela',
              'Sukarela',
              anytime: false,
              months: '1,2,3,4,5,6,7,8,9,10,12',
            ),
          ],
        ),
      );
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

    test('select hanya menerima jenis dari daftar pilihan', () async {
      final c = SetoranRutinController(
        service: buildApi(storage, server().call).simpanan,
      );
      await c.load();
      c.select(c.options.last);
      expect(c.selected.value!.uuid, 'k');
      c.select(const JenisSimpanan(uuid: 'asing', kategori: 'Sukarela'));
      expect(c.selected.value!.uuid, 'k');
    });

    testWidgets('jenis berupa kartu (bukan dropdown); ketuk kartu memilih', (
      tester,
    ) async {
      final c = Get.put(
        SetoranRutinController(
          service: buildApi(storage, server().call).simpanan,
        ),
      );
      await openOn(
        tester,
        AppRoutes.setoranRutin,
        () => const SetoranRutinView(),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('Suka'), findsOneWidget);
      expect(find.text('Qurban'), findsOneWidget);
      expect(find.text('Khusus'), findsOneWidget); // kategori sebagai subjudul
      expect(c.selected.value!.uuid, 's');

      Color cardColor(String title) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(title), matching: find.byType(Material))
                .first,
          )
          .color!;
      expect(cardColor('Suka'), AppColors.primary); // terpilih: marun penuh

      await tester.tap(find.text('Qurban'));
      await tester.pump();
      expect(c.selected.value!.uuid, 'k');
      expect(cardColor('Qurban'), AppColors.primary);
      expect(cardColor('Suka'), AppColors.surface);
    });

    testWidgets('badge nominal cepat mengisi setoran per bulan', (
      tester,
    ) async {
      final c = Get.put(
        SetoranRutinController(
          service: buildApi(storage, server().call).simpanan,
        ),
      );
      await openOn(
        tester,
        AppRoutes.setoranRutin,
        () => const SetoranRutinView(),
      );
      await tester.pumpAndSettle();

      c.amountError.value = 'Isi nominal setoran per bulan.';
      await tester.pump();
      await tester.tap(find.text('500.000'));
      await tester.pump();
      expect(c.amountC.text, '500.000');
      expect(c.amount.value, 500000);
      expect(c.amountError.value, isNull);
    });

    testWidgets('nominal kosong → layar PIN tidak dibuka, tidak ada POST', (
      tester,
    ) async {
      final s = server();
      final c = SetoranRutinController(
        service: buildApi(storage, s.call).simpanan,
      );
      await c.load();
      await c.confirm();
      expect(s.of('POST'), isEmpty);
      expect(c.amountError.value, isNotNull);
    });

    testWidgets('sukses: lembar → layar PIN → multipart dengan foto, ke detail', (
      tester,
    ) async {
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

      // Lembar konfirmasi: nominal besar, keterangan dan foto ikut diringkas.
      c.review();
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi setoran'), findsOneWidget);
      expect(find.text('Lebaran'), findsWidgets);
      expect(find.text('1 foto'), findsOneWidget);
      expect(
        find.text('Mulai berlaku setelah disetujui koperasi.'),
        findsOneWidget,
      );

      await tester.ensureVisible(sheetButton('Lanjutkan'));
      await tester.tap(sheetButton('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Ajukan setoran Rp. 200.000 / bulan'), findsOneWidget);
      await enterPin(tester, '123456');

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

  group('groupByMonth & rekeningLabel', () {
    PengajuanTarik at(String id, DateTime? d) =>
        PengajuanTarik(uuid: id, createdAt: d);

    test('per bulan sesuai urutan daftar; tanpa tanggal di akhir', () {
      final groups = groupByMonth([
        at('a', DateTime(2026, 11, 30)),
        at('b', DateTime(2026, 11, 2)),
        at('x', null),
        at('c', DateTime(2026, 10, 15)),
        at('d', DateTime(2025, 10, 1)), // tahun berbeda = kelompok berbeda
      ]);
      expect(groups.map((g) => g.$1), [
        'November 2026',
        'Oktober 2026',
        'Oktober 2025',
        'Tanpa tanggal',
      ]);
      expect(groups.first.$2.map((p) => p.uuid), ['a', 'b']);
      expect(groups.last.$2.single.uuid, 'x');
    });

    test('kosong → tanpa kelompok', () {
      expect(groupByMonth(<PengajuanTarik>[]), isEmpty);
    });

    test('rekening disamarkan 4 digit terakhir; tanpa nomor → null', () {
      expect(
        rekeningLabel('Bank Mandiri', '1420 0192 8374 1'),
        'ke Bank Mandiri •••• 3741',
      );
      expect(rekeningLabel(null, '123'), 'ke rekening •••• 123');
      expect(rekeningLabel('  ', '98765'), 'ke rekening •••• 8765');
      expect(rekeningLabel('BCA', null), isNull);
      expect(rekeningLabel('BCA', '  '), isNull);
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

    http.Response lists(http.Request req) =>
        req.url.path.endsWith('/my-pengajuan')
        ? _ok([setoranJson(status: 'Disetujui', active: false)])
        : _ok([
            {
              ...tarikJson(uuid: 'a', status: 'Selesai'),
              'created_at': '2026-11-20 10:00:00',
              'updated_at': '2026-11-30 09:00:00',
            },
            {...tarikJson(uuid: 'b'), 'created_at': '2026-10-05 08:00:00'},
          ]);

    testWidgets(
      'kartu penarikan: rekening tersamar, status + tanggal, nominal; '
      'dikelompokkan per bulan',
      (tester) async {
        final api = buildApi(storage, (req) async => lists(req));
        Get.put(PengajuanSayaController(service: api.simpanan));
        await openOn(
          tester,
          AppRoutes.pengajuanSaya,
          () => const PengajuanSayaView(),
        );

        expect(find.text('November 2026'), findsOneWidget);
        expect(find.text('Oktober 2026'), findsOneWidget);
        final nov = tester.getTopLeft(find.text('November 2026')).dy;
        final okt = tester.getTopLeft(find.text('Oktober 2026')).dy;
        expect(nov, lessThan(okt));

        expect(find.text('Simpanan Sukarela'), findsNWidgets(2));
        expect(find.text('ke Bank Mandiri •••• 3741'), findsNWidgets(2));
        expect(find.text('Rp. 500.000'), findsNWidgets(2));
        expect(
          find.text('· 30 Nov 2026'),
          findsOneWidget,
        ); // tanggal diperbarui
        // Status cukup teks berwarna, tanpa titik penanda.
        expect(find.byType(StatusBadge), findsNothing);
        final selesai = tester.widget<Text>(find.text('Selesai').last);
        expect(selesai.style!.color, AppColors.success);
        expect(find.text('· 5 Okt 2026'), findsOneWidget); // tanpa updated_at
        expect(find.text('/ bulan'), findsNothing);
        // Tab jenis setinggi 50, tanpa ikon centang (chip status juga tanpa).
        expect(
          tester.getSize(find.byType(SegmentedSwitch<JenisPengajuan>)).height,
          50,
        );
        expect(
          find.descendant(
            of: find.byType(SegmentedSwitch<JenisPengajuan>),
            matching: find.byIcon(Icons.check),
          ),
          findsNothing,
        );
        expect(find.byIcon(Icons.check), findsNothing); // chip status aktif pun
      },
    );

    testWidgets('kartu setoran: kategori, "/ bulan", status Dihentikan', (
      tester,
    ) async {
      final api = buildApi(storage, (req) async => lists(req));
      Get.put(PengajuanSayaController(service: api.simpanan));
      await openOn(
        tester,
        AppRoutes.pengajuanSaya,
        () => const PengajuanSayaView(),
      );
      await tester.tap(find.text('Setoran'));
      await tester.pumpAndSettle();

      expect(find.text('Rp. 200.000'), findsOneWidget);
      expect(find.text('/ bulan'), findsOneWidget);
      expect(find.text('Sukarela'), findsOneWidget);
      expect(find.text('Dihentikan'), findsOneWidget);
      expect(find.textContaining('••••'), findsNothing);
    });

    testWidgets('layar 320: nama panjang dan nominal besar tidak overflow', (
      tester,
    ) async {
      final api = buildApi(
        storage,
        (_) async => _ok([
          {
            ...tarikJson(),
            'nominal_tarik': 9999999999,
            'jenis_simpanan': jenisJson(
              'j',
              'Simpanan Sukarela Untuk Persiapan Hari Raya Idul Fitri',
              'Sukarela',
            ),
          },
        ]),
      );
      Get.put(PengajuanSayaController(service: api.simpanan));
      await openOn(
        tester,
        AppRoutes.pengajuanSaya,
        () => const PengajuanSayaView(),
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('9.999.999.999'), findsOneWidget);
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

    testWidgets('ringkasan datar; rincian bergaris tanpa ID pengajuan; '
        'jenis dan kategori dipisah', (tester) async {
      await show(tester, tarikDetail(), PengajuanTarik.fromJson(tarikJson()));
      expect(find.text('Nominal diterima'), findsOneWidget);
      expect(find.text('Rp. 500.000'), findsOneWidget);
      expect(find.text('Menunggu'), findsOneWidget); // chip status
      // Chip berlatar warna cukup teks, tanpa titik penanda.
      expect(find.byType(StatusBadge), findsNothing);
      expect(find.text('Simpanan Sukarela'), findsOneWidget);
      expect(find.text('Kategori'), findsOneWidget);
      expect(find.text('Sukarela'), findsOneWidget);
      // Dihapus atas permintaan pengguna (2026-12-05).
      expect(find.text('ID pengajuan'), findsNothing);
      expect(find.textContaining('tarik-1'), findsNothing);
      // Jenis, Kategori, Biaya admin, Dipotong, Rekening, Tanggal → 5 garis.
      expect(find.byType(DetailDivider), findsNWidgets(5));
    });

    _Server setoranDetail(Map<String, dynamic> json) =>
        _Server({'GET /pengajuan-simpanan/setor-1': (_) => _ok(json)});

    testWidgets('setoran: lampiran 0 disembunyikan; keterangan tampil', (
      tester,
    ) async {
      final json = {...setoranJson(), 'dokumen': <Object>[]};
      await show(tester, setoranDetail(json), PengajuanSetoran.fromJson(json));
      expect(find.text('Setoran per bulan'), findsOneWidget);
      expect(find.text('Rp. 200.000'), findsOneWidget);
      expect(find.text('Lampiran'), findsNothing);
      expect(find.text('Untuk lebaran'), findsOneWidget);
    });

    testWidgets('setoran: lampiran tampil bila ada foto', (tester) async {
      final json = setoranJson(); // 1 dokumen
      await show(tester, setoranDetail(json), PengajuanSetoran.fromJson(json));
      expect(find.text('Lampiran'), findsOneWidget);
      expect(find.text('1 foto'), findsOneWidget);
    });

    // Aksi sulit dibatalkan: kartu "Kelola" di akhir halaman → lembar bawah →
    // geseran penuh. Tidak ada tombol selebar layar di bilah bawah, dan
    // ketukan biasa tidak pernah cukup (diubah atas permintaan 2026-12-06).
    final slideHandle = find.byIcon(Icons.keyboard_double_arrow_right);

    Future<void> slideFully(WidgetTester tester) async {
      await tester.drag(slideHandle, const Offset(600, 0));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('aksi ada di kartu "Kelola" dan bukan di bilah bawah', (
      tester,
    ) async {
      await show(tester, tarikDetail(), PengajuanTarik.fromJson(tarikJson()));
      expect(find.text('Kelola pengajuan'), findsOneWidget);
      expect(find.text('Batalkan pengajuan'), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(PengajuanDetailView),
          matching: find.byType(Scaffold),
        ),
      );
      expect(scaffold.bottomNavigationBar, isNull);
      // Mengetuk tombol hanya membuka lembar; belum ada request apa pun.
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      expect(find.text('Batalkan pengajuan?'), findsOneWidget);
      expect(find.text('Simpanan Sukarela · Rp. 500.000'), findsOneWidget);
      expect(find.text('Geser untuk membatalkan'), findsOneWidget);
    });

    testWidgets('tombol aman di lembar → tidak ada DELETE, tetap di detail', (
      tester,
    ) async {
      final server = tarikDetail();
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pertahankan pengajuan'));
      await tester.pumpAndSettle();
      expect(server.of('DELETE'), isEmpty);
      expect(Get.currentRoute, AppRoutes.pengajuanDetail);
      expect(find.text('Batalkan pengajuan?'), findsNothing);
    });

    testWidgets('geseran setengah jalan atau ketukan → tidak ada DELETE', (
      tester,
    ) async {
      final server = tarikDetail();
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();

      await tester.tap(slideHandle);
      await tester.tap(find.text('Geser untuk membatalkan'));
      await tester.drag(slideHandle, const Offset(100, 0)); // < 90%
      await tester.pumpAndSettle();

      expect(server.of('DELETE'), isEmpty);
      expect(find.text('Batalkan pengajuan?'), findsOneWidget); // masih terbuka
    });

    testWidgets('geser penuh → DELETE, kembali, toast', (tester) async {
      final server = tarikDetail();
      await show(tester, server, PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      await slideFully(tester);

      expect(server.of('DELETE'), hasLength(1));
      expect(Get.currentRoute, '/awal');
      expect(toasts.messages.single, contains('Pengajuan dibatalkan'));
      await toasts.settle(tester);
    });

    testWidgets('server menolak batal → status disegarkan, kartu hilang', (
      tester,
    ) async {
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
      await slideFully(tester);

      expect(Get.currentRoute, AppRoutes.pengajuanDetail);
      expect(find.text('Kelola pengajuan'), findsNothing);
      expect(find.text('Batalkan pengajuan'), findsNothing);
      expect(toasts.messages.single, contains('Sudah disetujui'));
      await toasts.settle(tester);
    });

    testWidgets('pengajuan yang sudah diproses tidak punya kartu Kelola', (
      tester,
    ) async {
      final json = tarikJson(status: 'Selesai');
      await show(
        tester,
        _Server({'GET /pengajuan-tarik-simpanan/tarik-1': (_) => _ok(json)}),
        PengajuanTarik.fromJson(json),
      );
      expect(find.textContaining('Kelola'), findsNothing);
    });

    testWidgets(
      'setoran aktif: lembar menjelaskan akibat; geser → dihentikan',
      (tester) async {
        final json = setoranJson(status: 'Disetujui');
        final server = _Server({
          'GET /pengajuan-simpanan/setor-1': (_) => _ok(json),
          'DELETE /pengajuan-simpanan/setor-1': (_) => _ok(null),
        });
        await show(tester, server, PengajuanSetoran.fromJson(json));
        expect(find.text('Kelola setoran'), findsOneWidget);

        await tester.tap(find.text('Hentikan setoran'));
        await tester.pumpAndSettle();
        expect(find.text('Hentikan setoran rutin?'), findsOneWidget);
        expect(
          find.text('Simpanan Sukarela · Rp. 200.000 / bulan'),
          findsOneWidget,
        );
        expect(
          find.text('Setoran bulanan ini akan dinonaktifkan.'),
          findsOneWidget,
        );
        expect(find.textContaining('Saldo yang sudah'), findsWidgets);
        expect(
          find.text('Untuk memulai lagi, ajukan setoran baru.'),
          findsOneWidget,
        );
        expect(find.text('Tetap lanjutkan setoran'), findsOneWidget);
        expect(server.of('DELETE'), isEmpty);

        await slideFully(tester);
        expect(server.of('DELETE'), hasLength(1));
        expect(toasts.messages.single, contains('Setoran rutin dihentikan'));
        await toasts.settle(tester);
      },
    );

    testWidgets('layar 320: kartu Kelola dan lembar geser tanpa overflow', (
      tester,
    ) async {
      await show(tester, tarikDetail(), PengajuanTarik.fromJson(tarikJson()));
      await tester.tap(find.text('Batalkan pengajuan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
