import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/components/process_tracker.dart';
import 'package:koperasi/app/core/constants/global_constants.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/loan/bindings/loan_list_binding.dart';
import 'package:koperasi/app/modules/loan/bindings/pembiayaan_simulasi_binding.dart';
import 'package:koperasi/app/modules/loan/bindings/pengajuan_pembiayaan_binding.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_list_controller.dart';
import 'package:koperasi/app/modules/loan/controllers/pembiayaan_detail_controller.dart';
import 'package:koperasi/app/modules/loan/controllers/pembiayaan_simulasi_controller.dart';
import 'package:koperasi/app/modules/loan/controllers/pengajuan_pembiayaan_controller.dart';
import 'package:koperasi/app/modules/loan/dto/pengajuan_pembiayaan_dto.dart';
import 'package:koperasi/app/modules/loan/dto/simulasi_pembiayaan_dto.dart';
import 'package:koperasi/app/modules/loan/models/pembiayaan_record.dart';
import 'package:koperasi/app/modules/loan/models/pembiayaan_simulasi.dart';
import 'package:koperasi/app/modules/loan/views/loan_list_view.dart';
import 'package:koperasi/app/modules/loan/views/pembiayaan_detail_view.dart';
import 'package:koperasi/app/modules/loan/views/pembiayaan_simulasi_view.dart';
import 'package:koperasi/app/modules/loan/views/pengajuan_pembiayaan_view.dart';
import 'package:koperasi/app/modules/transaksi/controllers/transaksi_controller.dart';
import 'package:koperasi/app/routes/app_pages.dart';
import 'package:koperasi/app/services/loan_service.dart';
import 'package:koperasi/app/services/pembiayaan_service.dart';

import 'helpers/fake_api.dart';
import 'helpers/pin_keypad.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

Map<String, dynamic> kreditJson({
  String uuid = 'kredit-1',
  String status = 'Disetujui',
  String cara = 'Potong Gaji',
  List<Map<String, dynamic>>? jadwal,
}) => {
  'uuid': uuid,
  'kategori_pengajuan': 'Barang',
  'nominal_pembiayaan': 5250000,
  'tenor_bulan': 10,
  'angsuran_per_bulan': 525000,
  'status_pengajuan': status,
  'tanggal_pengajuan': '2026-10-20 14:00:00',
  'jadwal_angsuran': ?jadwal,
  'detail_barang': {
    'jenis_barang': 'Laptop',
    'merk': 'Asus',
    'tipe_model': 'Vivobook 14',
    'nama_dealer': 'Toko Maju',
    'harga_asli_barang': 5000000,
    'persen_margin': 15,
    'nominal_margin': 750000,
    'harga_jual_koperasi': 5750000,
    'uang_muka': 500000,
    'nilai_pembiayaan': 5250000,
    'biaya_administrasi': 0,
    'cara_bayar': cara,
  },
};

final jadwalContoh = [
  {
    'uuid': 'a1',
    'bulan_ke': 1,
    'total_angsuran': 525000,
    'status_pembayaran': 'Lunas',
    'tanggal_jatuh_tempo': '2026-11-20',
    'tanggal_bayar': '2026-11-19 08:00:00',
  },
  {
    'uuid': 'a2',
    'bulan_ke': 2,
    'total_angsuran': 525000,
    'status_pembayaran': 'Belum Bayar',
    'tanggal_jatuh_tempo': '2099-12-20',
  },
];

const simulasiRespons = {
  'harga_asli_barang': 5000000,
  'persen_margin': 15,
  'nominal_margin': 750000,
  'harga_jual_koperasi': 5750000,
  'uang_muka': 500000,
  'nilai_pembiayaan': 5250000,
  'tenor_bulan': 10,
  'angsuran_per_bulan': 525000,
};

const _input = SimulasiPembiayaanDto(
  hargaBarang: 5000000,
  uangMuka: 500000,
  tenorBulan: 10,
);

SimulasiPembiayaan _simulasi() =>
    SimulasiPembiayaan.tryParse(_input, simulasiRespons)!;

http.Response _ok(Object? data, {int code = 200}) =>
    jsonResponse(code, {'success': true, 'data': data});

http.Response _fail(int code, String message, {List<Object>? details}) =>
    jsonResponse(code, {
      'success': false,
      'error': {'code': 'X', 'message': message, 'details': ?details},
    });

void main() {
  late SessionStorage storage;
  late List<http.Request> requests;
  late Map<String, FutureOr<http.Response> Function(http.Request)> routes;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
    requests = [];
    routes = {
      'POST /pembiayaan/simulasi': (_) => _ok(simulasiRespons),
      'POST /pembiayaan/pengajuan': (_) => _ok(kreditJson(), code: 201),
      'GET /pembiayaan/riwayat': (_) => _ok([kreditJson()]),
      'GET /pinjaman/riwayat': (_) => _ok([]),
    };
  });
  tearDown(() async {
    Get.reset();
    await getIt.reset();
  });

  TestApi api() => buildApi(storage, (req) async {
    requests.add(req);
    final key = '${req.method} ${req.url.path.replaceFirst('/api/v1', '')}';
    final handler = routes[key];
    return handler == null ? _fail(404, 'tidak ada rute: $key') : handler(req);
  });

  List<http.Request> posts() => [
    for (final r in requests)
      if (r.method == 'POST') r,
  ];

  void screen(WidgetTester tester, {Size size = const Size(400, 2400)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('Model', () {
    test('membaca nominal_pembiayaan dan jadwal_angsuran', () {
      final r = PembiayaanRecord.fromJson(kreditJson(jadwal: jadwalContoh));
      expect(r.loan.nominalPinjaman, 5250000);
      expect(r.loan.angsuran, hasLength(2));
      expect(r.loan.paidCount, 1);
      expect(r.title, 'Asus Vivobook 14');
      expect(r.paymentNote, 'Dipotong dari gaji');
    });

    test('cara bayar selain potong gaji disebut apa adanya', () {
      expect(
        PembiayaanRecord.fromJson(kreditJson(cara: 'Tunai')).paymentNote,
        'Cara bayar: Tunai',
      );
    });

    test('data kosong atau bertipe aneh tidak membuat crash', () {
      for (final json in <Map<String, dynamic>>[
        {},
        {
          'detail_barang': 'x',
          'jadwal_angsuran': 'bukan daftar',
          'nominal_pembiayaan': 'abc',
        },
      ]) {
        final r = PembiayaanRecord.fromJson(json);
        expect(r.title, 'Kredit barang');
        expect(r.loan.angsuran, isEmpty);
        expect(r.barang, isNull);
      }
    });

    test('simulasi tanpa angka inti ditolak', () {
      expect(SimulasiPembiayaan.tryParse(_input, {}), isNull);
      expect(
        SimulasiPembiayaan.tryParse(_input, {'nilai_pembiayaan': 1}),
        isNull,
      );
    });
  });

  group('DTO', () {
    test('simulasi tidak mengirim persen_margin', () {
      expect(_input.toJson(), {
        'harga_asli_barang': 5000000,
        'uang_muka': 500000,
        'tenor_bulan': 10,
      });
    });

    test('pengajuan: potong gaji, tanpa biaya atau margin dari klien', () {
      const dto = PengajuanPembiayaanDto(
        simulasi: _input,
        jenisBarang: ' Laptop ',
        merk: 'Asus',
        tipeModel: 'V14',
        pin: '123456',
        namaDealer: '  ',
        namaPenjual: 'Budi',
      );
      final fields = dto.toFields();
      expect(fields['jenis_barang'], 'Laptop');
      expect(fields['cara_bayar'], 'Potong Gaji');
      expect(fields['nama_penjual'], 'Budi');
      expect(fields.containsKey('nama_dealer'), isFalse);
      for (final forbidden in [
        'biaya_administrasi',
        'adm_pickup',
        'persen_margin',
      ]) {
        expect(fields.containsKey(forbidden), isFalse, reason: forbidden);
      }
    });
  });

  group('PembiayaanService', () {
    test('riwayat: terbaru dulu dengan filter status', () async {
      await api().pembiayaan.getRiwayat(status: 'Lunas');
      expect(requests.single.url.queryParameters, {
        'page': '1',
        'limit': '10',
        'status_pengajuan': 'Lunas',
        'sortBy': 'created_at',
        'sortOrder': 'DESC',
      });
      expect(requests.single.headers['Authorization'], 'Bearer t');
    });

    test('detail memakai uuid pada path', () async {
      routes['GET /pembiayaan/riwayat/abc'] = (_) =>
          _ok(kreditJson(jadwal: jadwalContoh));
      final r = await api().pembiayaan.getRiwayatDetail('abc');
      expect(r.loan.angsuran, hasLength(2));
    });

    test('respons simulasi tidak lengkap → ApiException', () async {
      routes['POST /pembiayaan/simulasi'] = (_) => _ok({});
      await expectLater(
        api().pembiayaan.simulate(_input),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'c', 'INVALID_RESPONSE'),
        ),
      );
    });

    test('galat server dipetakan', () async {
      for (final code in [400, 403, 404, 500]) {
        routes['GET /pembiayaan/riwayat'] = (_) => _fail(code, 'pesan $code');
        await expectLater(
          api().pembiayaan.getRiwayat(),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 's', code)),
        );
      }
    });
  });

  group('PembiayaanSimulasiController', () {
    PembiayaanSimulasiController build({Duration debounce = Duration.zero}) =>
        PembiayaanSimulasiController(
          service: api().pembiayaan,
          debounce: debounce,
        );

    void fill(
      PembiayaanSimulasiController c,
      String price,
      String down, [
      int? tenor = 10,
    ]) {
      c.priceC.text = price;
      c.downC.text = down;
      c.tenor.value = tenor;
      c.recalculate();
    }

    test('input belum sah → tanpa request', () async {
      final c = build();
      fill(c, '', '');
      expect(c.incompleteHint, 'Isi harga barang.');
      fill(c, '0', '');
      expect(c.priceError.value, isNotNull);
      fill(c, '1.000.000', '1.000.000');
      expect(c.downError.value, contains('lebih kecil'));
      fill(c, '1.000.000', '', null);
      expect(c.incompleteHint, 'Pilih tenor.');
      await Future<void>.delayed(Duration.zero);
      expect(requests, isEmpty);
      c.submit(); // tidak ada hasil: tidak melakukan apa pun
    });

    test('uang muka tepat di bawah harga diterima; kosong = 0', () async {
      final c = build();
      fill(c, '1.000.000', '999.999');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.downError.value, isNull);
      fill(c, '1.000.000', '');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(jsonDecode(requests.last.body)['uang_muka'], 0);
      expect(c.result.value!.angsuranPerBulan, 525000);
    });

    test('tenor dibatasi 1 sampai 10 bulan', () {
      expect(PembiayaanSimulasiController.tenorLabels, hasLength(10));
      final c = build()..selectTenor('10 bulan');
      expect(c.tenor.value, 10);
      c.selectTenor('11 bulan');
      expect(c.tenor.value, isNull);
    });

    testWidgets('mengetik cepat → hanya satu request (nilai terakhir)', (
      tester,
    ) async {
      final c = build(debounce: const Duration(milliseconds: 400));
      fill(c, '1.000.000', '');
      await tester.pump(const Duration(milliseconds: 100));
      fill(c, '2.000.000', '');
      await tester.pump(const Duration(milliseconds: 500));
      expect(requests, hasLength(1));
      expect(jsonDecode(requests.single.body)['harga_asli_barang'], 2000000);
    });

    test('jawaban lama yang terlambat diabaikan', () async {
      final slow = Completer<http.Response>();
      var calls = 0;
      routes['POST /pembiayaan/simulasi'] = (_) => ++calls == 1
          ? slow.future
          : _ok({...simulasiRespons, 'angsuran_per_bulan': 222});
      final c = build();
      fill(c, '1.000.000', '');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      fill(c, '2.000.000', '');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      slow.complete(_ok({...simulasiRespons, 'angsuran_per_bulan': 111}));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.result.value!.angsuranPerBulan, 222);
    });

    test('galat server tampil sebagai pesan simulasi', () async {
      routes['POST /pembiayaan/simulasi'] = (_) => _fail(400, 'Tidak bisa');
      final c = build();
      fill(c, '1.000.000', '');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.simulationError.value, 'Tidak bisa');
      expect(c.isSimulating.value, isFalse);
    });

    testWidgets('layar simulasi sempit: hasil tampil tanpa overflow', (
      tester,
    ) async {
      screen(tester, size: const Size(320, 640));
      final c = Get.put(build());
      await tester.pumpWidget(
        const GetMaterialApp(home: PembiayaanSimulasiView()),
      );
      fill(c, '5.000.000', '500.000');
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Rp. 525.000'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('PengajuanPembiayaanController', () {
    PengajuanPembiayaanController build() => PengajuanPembiayaanController(
      service: api().pembiayaan,
      simulation: _simulasi(),
    );

    void fillGoods(PengajuanPembiayaanController c) {
      c.jenisC.text = 'Laptop';
      c.merkC.text = 'Asus';
      c.tipeC.text = 'Vivobook 14';
    }

    testWidgets(
      'kolom wajib kosong atau > 100 karakter → layar PIN tidak dibuka, tanpa request',
      (tester) async {
        final c = build();
        await c.confirm();
        expect(c.fieldErrors.keys, {'jenis_barang', 'merk', 'tipe_model'});

        fillGoods(c);
        c.dealerC.text = 'a' * 101;
        await c.confirm();
        expect(c.fieldErrors['nama_dealer'], 'Maksimal 100 karakter.');
        expect(posts(), isEmpty);

        c.dealerC.text = 'a' * 100;
        expect(c.validateFields(), isTrue);
      },
    );

    test(
      'submitWithPin: PIN salah diteruskan ke layar PIN, satu request',
      () async {
        routes['POST /pembiayaan/pengajuan'] = (_) =>
            _fail(401, 'PIN yang dimasukkan salah.');
        final c = build();
        fillGoods(c);
        await expectLater(
          c.submitWithPin('123456'),
          throwsA(
            isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
          ),
        );
        expect(posts(), hasLength(1));
        expect(c.fieldErrors, isEmpty);
      },
    );

    test('submitWithPin: galat validasi server dipetakan ke kolom', () async {
      routes['POST /pembiayaan/pengajuan'] = (_) => _fail(
        400,
        'Data tidak valid',
        details: [
          {'field': 'merk', 'message': 'Merek tidak dikenal'},
        ],
      );
      final c = build();
      fillGoods(c);
      await expectLater(
        c.submitWithPin('123456'),
        throwsA(isA<ApiException>()),
      );
      expect(c.fieldErrors['merk'], 'Merek tidak dikenal');
    });

    testWidgets('galat per kolom dari server → layar PIN dan lembar ditutup, '
        'kolomnya terlihat', (tester) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      routes['POST /pembiayaan/pengajuan'] = (_) => _fail(
        400,
        'Data tidak valid',
        details: [
          {'field': 'merk', 'message': 'Merek tidak dikenal'},
        ],
      );
      screen(tester);
      final c = Get.put(build());
      await tester.pumpWidget(
        GetMaterialApp(
          home: const PengajuanPembiayaanView(),
          getPages: [pinEntryPage()],
        ),
      );
      fillGoods(c);
      c.review();
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi kredit'), findsOneWidget);
      expect(find.text('Angsuran per bulan'), findsWidgets);

      await tester.ensureVisible(sheetButton('Lanjutkan'));
      await tester.tap(sheetButton('Lanjutkan'));
      await tester.pumpAndSettle();
      await enterPin(tester, '123456');

      expect(pinScreen, findsNothing);
      expect(find.text('Konfirmasi kredit'), findsNothing);
      expect(find.text('Merek tidak dikenal'), findsOneWidget);
      expect(toasts.messages.single, contains('Data tidak valid'));
      await toasts.settle(tester);
    });

    testWidgets('tanpa simulasi → penjelasan, bukan form', (tester) async {
      Get.put(PengajuanPembiayaanController(service: api().pembiayaan));
      await tester.pumpWidget(
        const GetMaterialApp(home: PengajuanPembiayaanView()),
      );
      expect(find.text('Belum ada simulasi'), findsOneWidget);
    });

    // Memakai binding asli: kembali ke tab Pinjam dengan offAllNamed harus
    // membuat controller baru yang berfungsi, di segmen Kredit Barang.
    testWidgets('alur penuh: Pinjam → simulasi → ajukan → kembali ke daftar', (
      tester,
    ) async {
      screen(tester);
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final services = api();
      await getIt.reset();
      getIt.registerSingleton<LoanService>(services.loan);
      getIt.registerSingleton<PembiayaanService>(services.pembiayaan);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.loanList,
          getPages: [
            GetPage(
              name: AppRoutes.loanList,
              page: () => const LoanListView(),
              binding: LoanListBinding(),
            ),
            GetPage(
              name: AppRoutes.pembiayaanSimulasi,
              page: () => const PembiayaanSimulasiView(),
              binding: PembiayaanSimulasiBinding(),
            ),
            GetPage(
              name: AppRoutes.pembiayaanAjukan,
              page: () => const PengajuanPembiayaanView(),
              binding: PengajuanPembiayaanBinding(),
            ),
            pinEntryPage(),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kredit Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Asus Vivobook 14'), findsOneWidget);

      await tester.tap(find.text('Simulasi Kredit Barang'));
      await tester.pumpAndSettle();
      final simulation = Get.find<PembiayaanSimulasiController>();
      simulation.priceC.text = '5.000.000';
      simulation.downC.text = '500.000';
      simulation.selectTenor('10 bulan');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut Ajukan'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Laptop');
      await tester.enterText(fields.at(1), 'Asus');
      await tester.enterText(fields.at(2), 'Vivobook 14');
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(sheetButton('Lanjutkan'));
      await tester.tap(sheetButton('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Ajukan kredit Asus Vivobook 14'), findsOneWidget);
      await enterPin(tester, '123456');

      expect(tester.takeException(), isNull);
      expect(Get.currentRoute, AppRoutes.loanList);
      expect(find.text('Asus Vivobook 14'), findsOneWidget);
      expect(Get.find<LoanListController>().showPembiayaan.value, isTrue);
      final body = utf8.decode(posts().last.bodyBytes, allowMalformed: true);
      expect(body, contains('name="uang_muka"'));
      expect(body, contains('500000'));
      expect(body, isNot(contains('biaya_administrasi')));
      expect(toasts.messages.last, contains('Pengajuan kredit terkirim'));
      await toasts.settle(tester);
    });
  });

  group('Tab Pinjam: segmen Kredit Barang', () {
    testWidgets('data kredit baru diminta setelah segmen dibuka', (
      tester,
    ) async {
      screen(tester, size: const Size(320, 1200));
      final services = api();
      Get.put(LoanListController(service: services.loan));
      await getIt.reset();
      getIt.registerSingleton<PembiayaanService>(services.pembiayaan);
      getIt.registerSingleton<LoanService>(services.loan);
      LoanListBinding().dependencies();

      await tester.pumpWidget(
        GetMaterialApp(
          home: const LoanListView(),
          getPages: [
            GetPage(
              name: AppRoutes.pembiayaanDetail,
              page: () => const Scaffold(body: Text('DETAIL KREDIT')),
            ),
            GetPage(
              name: AppRoutes.loanSimulation,
              page: () => const Scaffold(body: Text('SIMULASI DANA')),
            ),
            GetPage(
              name: AppRoutes.pembiayaanSimulasi,
              page: () => const Scaffold(body: Text('SIMULASI KREDIT')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.url.path.contains('pembiayaan')), isEmpty);
      expect(find.text('Belum ada pengajuan pinjaman'), findsOneWidget);

      await tester.tap(find.text('Kredit Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Rp. 5.250.000'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Chip status menyaring segmen yang sedang tampil.
      await tester.tap(find.text('Menunggu Persetujuan'));
      await tester.pumpAndSettle();
      expect(
        requests.last.url.queryParameters['status_pengajuan'],
        'Menunggu Persetujuan',
      );
      expect(requests.last.url.path, endsWith('/pembiayaan/riwayat'));

      await tester.tap(find.text('Asus Vivobook 14'));
      await tester.pumpAndSettle();
      expect(find.text('DETAIL KREDIT'), findsOneWidget);
    });

    testWidgets(
      'kedua tombol simulasi tetap ada dan berfungsi di segmen kredit',
      (tester) async {
        screen(tester, size: const Size(320, 1200));
        final services = api();
        Get.put(LoanListController(service: services.loan));
        await getIt.reset();
        getIt.registerSingleton<PembiayaanService>(services.pembiayaan);
        getIt.registerSingleton<LoanService>(services.loan);
        LoanListBinding().dependencies();
        await tester.pumpWidget(
          GetMaterialApp(
            home: const LoanListView(),
            getPages: [
              GetPage(
                name: AppRoutes.loanSimulation,
                page: () => const Scaffold(body: Text('SIMULASI DANA')),
              ),
              GetPage(
                name: AppRoutes.pembiayaanSimulasi,
                page: () => const Scaffold(body: Text('SIMULASI KREDIT')),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Kredit Barang')); // segmen
        await tester.pumpAndSettle();
        expect(find.text('Simulasi Dana Tunai'), findsOneWidget);
        expect(find.text('Simulasi Kredit Barang'), findsOneWidget);

        // Tombol dana tunai tetap ke simulasi dana, walau segmen kredit terbuka.
        await tester.tap(find.text('Simulasi Dana Tunai'));
        await tester.pumpAndSettle();
        expect(find.text('SIMULASI DANA'), findsOneWidget);
      },
    );
  });

  group('PembiayaanDetailView', () {
    testWidgets('barang, harga, proses, dan jadwal; muat di layar sempit', (
      tester,
    ) async {
      screen(tester, size: const Size(320, 4000));
      routes['GET /pembiayaan/riwayat/kredit-1'] = (_) =>
          _ok(kreditJson(jadwal: jadwalContoh));
      Get.put(
        PembiayaanDetailController(
          service: api().pembiayaan,
          initial: PembiayaanRecord.fromJson(kreditJson()),
        ),
      );
      await tester.pumpWidget(
        const GetMaterialApp(home: PembiayaanDetailView()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProcessTracker), findsOneWidget);
      expect(find.text('Dipotong dari gaji · 1 dari 2 lunas'), findsOneWidget);
      expect(find.text('Toko Maju'), findsOneWidget);
      expect(find.text('Rp. 5.750.000'), findsOneWidget);
      expect(find.text('Biaya administrasi'), findsNothing); // nol
      // Jadwal ada di tab sendiri, bukan di dasar halaman.
      expect(find.text('Angsuran ke-1'), findsNothing);
      await tester.tap(find.text('Jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('Angsuran ke-1'), findsOneWidget);
      expect(find.text('Toko Maju'), findsNothing);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, Colors.white); // seragam dengan lainnya
      expect(tester.takeException(), isNull);
    });
  });

  group('Transaksi: angsuran kredit barang', () {
    TransaksiController build() {
      final services = api();
      return TransaksiController(
        simpanan: services.simpanan,
        loan: services.loan,
        pembiayaan: services.pembiayaan,
      );
    }

    setUp(() {
      routes['GET /simpanan/riwayat'] = (_) => _ok([]);
      routes['GET /pembiayaan/riwayat/kredit-1'] = (_) =>
          _ok(kreditJson(jadwal: jadwalContoh));
    });

    test('angsuran lunas masuk garis waktu dengan nama sendiri', () async {
      final c = build();
      await c.load();
      final item = c.items.single;
      expect(item.title, 'Angsuran Kredit Barang');
      expect(item.pembiayaan!.title, 'Asus Vivobook 14');
      expect(item.nominal, 525000);
      expect(c.angsuranError.value, isNull);
    });

    test('daftar kredit gagal → angsuran pinjaman tetap tampil', () async {
      routes['GET /pembiayaan/riwayat'] = (_) => _fail(500, 'Kredit gagal');
      routes['GET /pinjaman/riwayat'] = (_) => _ok([
        {'uuid': 'p1', 'status_pengajuan': 'Disetujui'},
      ]);
      routes['GET /pinjaman/riwayat/p1'] = (_) => _ok({
        'uuid': 'p1',
        'status_pengajuan': 'Disetujui',
        'angsuran': jadwalContoh,
      });
      final c = build();
      await c.load();
      expect(c.items.single.title, 'Angsuran Pinjaman');
      expect(c.angsuranError.value, 'Kredit gagal');

      // Pulih: coba lagi menambahkan angsuran kredit.
      routes['GET /pembiayaan/riwayat'] = (_) => _ok([kreditJson()]);
      await c.retryAngsuran();
      expect(c.items, hasLength(2));
      expect(c.angsuranError.value, isNull);
    });
  });
}
