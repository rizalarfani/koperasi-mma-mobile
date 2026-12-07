import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/utils/image_utils.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_apply_controller.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_simulation_controller.dart';
import 'package:koperasi/app/modules/loan/models/loan_product.dart';
import 'package:koperasi/app/modules/loan/models/loan_simulation.dart';
import 'package:koperasi/app/core/utils/photo_attachment_mixin.dart';
import 'package:koperasi/app/modules/loan/views/widgets/loan_apply_sheet.dart';
import 'package:koperasi/app/modules/pin_entry/controllers/pin_entry_controller.dart';

import 'helpers/fake_api.dart';
import 'helpers/pin_keypad.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

const _uuid = 'b0000000-0000-4000-8000-000000000001';

Map<String, dynamic> _productJson() => {
  'uuid': _uuid,
  'nama_produk': 'Pinjaman Reguler',
  'suku_bunga_tahunan': 12,
  'tipe_bunga': 'Flat',
  'persen_biaya_admin': 1,
  'plafon_min': 1000000,
  'plafon_max': 50000000,
  'tenor_max_bulan': 36,
};

Map<String, dynamic> _simulationBody(int nominal, int tenor) {
  final monthly = (nominal + nominal * 0.01 * tenor) / tenor;
  final admin = nominal * 0.01;
  return {
    'success': true,
    'data': {
      'produk': _productJson(),
      'simulasi': {
        'nominal_pinjaman': nominal,
        'tenor_bulan': tenor,
        'biaya_admin': admin,
        'dana_diterima': nominal - admin,
        'angsuran_per_bulan': monthly,
        'total_bunga': monthly * tenor - nominal,
        'total_pembayaran': monthly * tenor,
      },
      'jadwal_angsuran': [
        {
          'bulan': 1,
          'angsuran': monthly,
          'pokok': nominal / tenor,
          'bunga': monthly - nominal / tenor,
          'sisa_pinjaman': nominal - nominal / tenor,
        },
      ],
    },
  };
}

LoanSimulation _simulation() => LoanSimulation.tryParse(
  LoanProduct.tryParse(_productJson())!,
  _simulationBody(12000000, 12)['data'] as Map<String, dynamic>,
)!;

PickedImage _image(String name) =>
    PickedImage(bytes: Uint8List.fromList([137, 80, 78, 71]), filename: name);

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 'tok', refreshToken: 'r');
  });
  tearDown(Get.reset);

  group('LoanSimulationController: produk', () {
    test('memuat produk dari API; tenor mengikuti tenor maksimum', () async {
      final api = buildApi(storage, (req) async {
        expect(req.url.path, '/api/v1/produk-pinjaman');
        return jsonResponse(200, {
          'data': [_productJson()],
          'meta': null,
        });
      });
      final c = LoanSimulationController(service: api.loan);
      expect(
        c.isLoadingProducts.value,
        isTrue,
        reason: 'shimmer langsung tampil',
      );
      await c.loadProducts();
      expect(c.isLoadingProducts.value, isFalse);
      expect(c.productsError.value, isNull);
      expect(c.products.single.name, 'Pinjaman Reguler');
      c.selectProduct(c.products.single);
      expect(c.tenorLabels, [
        '3 Bulan',
        '6 Bulan',
        '12 Bulan',
        '24 Bulan',
        '36 Bulan',
      ]);
    });

    test('gagal → pesan server; coba lagi berhasil menghapus galat', () async {
      var fail = true;
      final api = buildApi(
        storage,
        (_) async => fail
            ? jsonResponse(500, {
                'error': {'code': 'X', 'message': 'Server sedang bermasalah'},
              })
            : jsonResponse(200, {
                'data': [_productJson()],
              }),
      );
      final c = LoanSimulationController(service: api.loan);
      await c.loadProducts();
      expect(c.productsError.value, 'Server sedang bermasalah');
      expect(c.products, isEmpty);
      expect(c.isLoadingProducts.value, isFalse);

      fail = false;
      await c.loadProducts();
      expect(c.productsError.value, isNull);
      expect(c.products, hasLength(1));
    });

    test('tanpa koneksi → pesan, bukan crash', () async {
      final api = buildApi(
        storage,
        (_) async => throw http.ClientException('putus'),
      );
      final c = LoanSimulationController(service: api.loan);
      await c.loadProducts();
      expect(c.productsError.value, isNotNull);
    });
  });

  group('LoanSimulationController: simulasi dari server', () {
    late List<http.Request> simulateCalls;
    late Completer<void>? gate;

    Future<http.Response> handler(http.Request req) async {
      if (req.url.path.endsWith('/produk-pinjaman')) {
        return jsonResponse(200, {
          'data': [_productJson()],
        });
      }
      simulateCalls.add(req);
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if (gate != null) await gate!.future;
      return jsonResponse(
        200,
        _simulationBody(
          body['nominal_pinjaman'] as int,
          body['tenor_bulan'] as int,
        ),
      );
    }

    setUp(() {
      simulateCalls = [];
      gate = null;
    });

    Future<LoanSimulationController> ready(
      WidgetTester tester, {
      Duration debounce = const Duration(milliseconds: 400),
    }) async {
      final api = buildApi(storage, handler);
      final c = Get.put(
        LoanSimulationController(service: api.loan, debounce: debounce),
      );
      await tester.pump();
      c.selectProduct(c.products.single);
      return c;
    }

    void fill(
      LoanSimulationController c,
      String amount, {
      String tenor = '12 Bulan',
    }) {
      c.selectTenor(tenor);
      c.amountC.text = amount;
      c.onAmountChanged(amount);
    }

    testWidgets('request baru dikirim setelah jeda; hasil dari angka server', (
      tester,
    ) async {
      final c = await ready(tester);
      fill(c, '12.000.000');
      expect(c.isSimulating.value, isTrue);
      expect(c.incompleteHint, 'Menghitung simulasi…');

      await tester.pump(const Duration(milliseconds: 399));
      expect(simulateCalls, isEmpty, reason: 'belum melewati jeda 400 ms');

      await tester.pump(const Duration(milliseconds: 2));
      await tester.pump();
      expect(simulateCalls, hasLength(1));
      expect(jsonDecode(simulateCalls.single.body), {
        'produk_pinjaman_uuid': _uuid,
        'nominal_pinjaman': 12000000,
        'tenor_bulan': 12,
      });
      expect(simulateCalls.single.headers['Authorization'], 'Bearer tok');
      expect(c.result.value!.monthlyInstallment, 1120000);
      expect(c.isSimulating.value, isFalse);
      expect(c.incompleteHint, isNull);
    });

    testWidgets('mengetik cepat → hanya satu request (nilai terakhir)', (
      tester,
    ) async {
      final c = await ready(tester);
      c.selectTenor('12 Bulan');
      for (final text in ['1', '12', '120', '1.200', '12.000.000']) {
        c.amountC.text = text;
        c.onAmountChanged(text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(simulateCalls, hasLength(1));
      expect(c.result.value!.principal, 12000000);
    });

    testWidgets('jawaban lama yang datang terlambat diabaikan', (tester) async {
      final c = await ready(tester, debounce: Duration.zero);
      gate = Completer<void>();
      fill(c, '5.000.000'); // request #1 menggantung di server
      await tester.pump();
      expect(simulateCalls, hasLength(1));

      final first = gate!;
      gate = null; // request #2 langsung dijawab
      c.amountC.text = '9.000.000';
      c.onAmountChanged('9.000.000');
      await tester.pump();
      expect(c.result.value!.principal, 9000000);

      first.complete(); // jawaban #1 baru tiba
      await tester.pump();
      expect(
        c.result.value!.principal,
        9000000,
        reason: 'tidak ditimpa hasil lama',
      );
      expect(c.isSimulating.value, isFalse);
    });

    testWidgets('di luar plafon → galat lokal, TANPA request', (tester) async {
      final c = await ready(tester);
      fill(c, '500.000');
      await tester.pump(const Duration(seconds: 1));
      expect(c.amountError.value, 'Minimal Rp. 1.000.000');
      expect(c.isSimulating.value, isFalse);
      expect(simulateCalls, isEmpty);

      c.amountC.text = '60.000.000';
      c.onAmountChanged('60.000.000');
      await tester.pump(const Duration(seconds: 1));
      expect(c.amountError.value, 'Maksimal Rp. 50.000.000');
      expect(simulateCalls, isEmpty);
    });

    testWidgets('tenor atau nominal belum diisi → tidak ada request', (
      tester,
    ) async {
      final c = await ready(tester);
      c.amountC.text = '12.000.000';
      c.onAmountChanged('12.000.000'); // tenor belum dipilih
      await tester.pump(const Duration(seconds: 1));
      expect(c.incompleteHint, 'Pilih tenor pinjaman.');
      expect(simulateCalls, isEmpty);
    });

    testWidgets('mengubah input membatalkan simulasi yang menunggu jeda', (
      tester,
    ) async {
      final c = await ready(tester);
      fill(c, '12.000.000');
      await tester.pump(const Duration(milliseconds: 200));
      c.amountC.text = '';
      c.onAmountChanged('');
      await tester.pump(const Duration(seconds: 1));
      expect(simulateCalls, isEmpty);
      expect(c.isSimulating.value, isFalse);
      expect(c.result.value, isNull);
    });

    testWidgets(
      'server menolak (400) → pesan server jadi petunjuk, tanpa hasil',
      (tester) async {
        final api = buildApi(storage, (req) async {
          if (req.url.path.endsWith('/produk-pinjaman')) {
            return jsonResponse(200, {
              'data': [_productJson()],
            });
          }
          return jsonResponse(400, {
            'error': {
              'code': 'BAD_REQUEST',
              'message':
                  'Tenor pinjaman harus berada di antara 1 hingga 36 bulan.',
            },
          });
        });
        final c = Get.put(
          LoanSimulationController(service: api.loan, debounce: Duration.zero),
        );
        await tester.pump();
        c.selectProduct(c.products.single);
        fill(c, '12.000.000');
        await tester.pump();
        expect(c.result.value, isNull);
        expect(c.isSimulating.value, isFalse);
        expect(
          c.simulationError.value,
          'Tenor pinjaman harus berada di antara 1 hingga 36 bulan.',
        );
        expect(
          c.incompleteHint,
          'Tenor pinjaman harus berada di antara 1 hingga 36 bulan.',
        );

        // Mengubah input menghapus galat lama.
        c.amountC.text = '11.000.000';
        c.onAmountChanged('11.000.000');
        expect(c.simulationError.value, isNull);
      },
    );

    testWidgets('submit membuka hasil hanya bila simulasi ada', (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: const SizedBox(),
          getPages: [
            GetPage(
              name: '/loan-result',
              page: () => const Scaffold(body: Text('HASIL')),
            ),
          ],
        ),
      );
      final c = await ready(tester, debounce: Duration.zero);
      c.submit();
      await tester.pumpAndSettle();
      expect(find.text('HASIL'), findsNothing);

      fill(c, '12.000.000');
      await tester.pump();
      c.submit();
      await tester.pumpAndSettle();
      expect(find.text('HASIL'), findsOneWidget);
      expect(Get.arguments, same(c.result.value));
    });
  });

  group('LoanApplyController', () {
    late ToastRecorder toasts;
    late List<http.Request> requests;
    late Future<http.Response> Function(http.Request) respond;

    setUp(() {
      toasts = ToastRecorder();
      requests = [];
      respond = (_) async => jsonResponse(201, {
        'data': {'uuid': 'new', 'status_pengajuan': 'Menunggu Persetujuan'},
      });
    });
    tearDown(() => toasts.dispose());

    LoanApplyController build({
      Future<PickedImage?> Function(ImageSource)? pick,
      LoanSimulation? simulation,
      bool withSimulation = true,
    }) {
      final api = buildApi(storage, (req) async {
        requests.add(req);
        return respond(req);
      });
      return Get.put(
        LoanApplyController(
          service: api.loan,
          simulation: withSimulation ? (simulation ?? _simulation()) : null,
          pickImage: pick,
        ),
      );
    }

    Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
      GetMaterialApp(
        home: const SizedBox(),
        getPages: [
          GetPage(
            name: '/home',
            page: () => const Scaffold(body: Text('BERANDA')),
          ),
          pinEntryPage(),
        ],
      ),
    );

    /// "Lanjutkan" di lembar → layar PIN → ketik [pin]. Menunggu `confirm`.
    Future<void> confirmWithPin(
      WidgetTester tester,
      LoanApplyController c, [
      String pin = '123456',
    ]) async {
      final done = c.confirm();
      await tester.pumpAndSettle();
      expect(pinScreen, findsOneWidget);
      await enterPin(tester, pin);
      if (pinScreen.evaluate().isNotEmpty) await cancelPin(tester);
      await done;
    }

    String bodyOf(http.Request r) =>
        utf8.decode(r.bodyBytes, allowMalformed: true);

    testWidgets(
      'tujuan lebih dari 1000 karakter → galat, layar PIN tidak dibuka; tepat 1000 diterima',
      (tester) async {
        await pumpApp(tester);
        final c = build();
        c.purposeC.text = 'a' * 1001;
        await c.confirm();
        await tester.pumpAndSettle();
        expect(c.purposeError.value, 'Maksimal 1000 karakter.');
        expect(pinScreen, findsNothing);
        expect(requests, isEmpty);

        c.purposeC.text = 'a' * 1000;
        c.onPurposeChanged('');
        await confirmWithPin(tester, c);
        expect(requests, hasLength(1));
        await toasts.settle(tester);
      },
    );

    testWidgets('tanpa hasil simulasi → tidak melakukan apa pun', (
      tester,
    ) async {
      await pumpApp(tester);
      final c = build(withSimulation: false);
      await c.confirm();
      c.openSheet();
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      expect(pinScreen, findsNothing);
    });

    testWidgets(
      'sukses: layar PIN → multipart lengkap, toast sukses, ke beranda',
      (tester) async {
        await pumpApp(tester);
        final c = build();
        c.photos.add(_image('ktp.png'));
        c.photos.add(_image('slip.png'));
        c.purposeC.text = '  Modal usaha  ';

        final done = c.confirm();
        await tester.pumpAndSettle();
        expect(find.text('Ajukan pinjaman Rp. 12.000.000'), findsOneWidget);
        await enterPin(tester, '654321');
        await done;

        final body = bodyOf(requests.single);
        expect(requests.single.url.path, '/api/v1/pinjaman/pengajuan');
        expect(body, contains('name="pin"'));
        expect(body, contains('654321'));
        expect(body, contains('Modal usaha'));
        expect(body, contains('name="dokumen"; filename="ktp.png"'));
        expect(body, contains('name="dokumen"; filename="slip.png"'));
        expect(body, contains('12000000'));
        expect(body, contains(_uuid));
        expect(toasts.messages, ['Berhasil\nPengajuan pinjaman terkirim']);
        expect(
          toasts.toasts.single.backgroundColor,
          isNull,
          reason: 'toast sukses bergaya bawaan (hitam)',
        );
        expect(find.text('BERANDA'), findsOneWidget);
        // Layar PIN sudah ditutup: PIN tidak hidup lebih lama.
        expect(Get.isRegistered<PinEntryController>(), isFalse);
        await toasts.settle(tester);
      },
    );

    testWidgets(
      'PIN salah (401) → pesan di layar PIN tanpa toast, tetap di layar, tidak ke beranda',
      (tester) async {
        await pumpApp(tester);
        respond = (_) async => jsonResponse(401, {
          'error': {
            'code': 'UNAUTHORIZED',
            'message': 'PIN yang dimasukkan salah.',
          },
        });
        final c = build();
        final done = c.confirm();
        await tester.pumpAndSettle();
        await enterPin(tester, '111111');

        expect(find.text('PIN yang dimasukkan salah.'), findsOneWidget);
        expect(pinScreen, findsOneWidget);
        expect(find.text('BERANDA'), findsNothing);
        expect(toasts.messages, isEmpty);
        expect(requests, hasLength(1));
        await cancelPin(tester);
        await done;
      },
    );

    testWidgets('"PIN belum diatur" (400) → pesan dan tombol Atur PIN', (
      tester,
    ) async {
      await pumpApp(tester);
      respond = (_) async => jsonResponse(400, {
        'error': {
          'code': 'BAD_REQUEST',
          'message': 'PIN belum diatur. Silakan atur PIN terlebih dahulu.',
        },
      });
      final c = build();
      final done = c.confirm();
      await tester.pumpAndSettle();
      await enterPin(tester, '111111');
      expect(
        find.text('PIN belum diatur. Silakan atur PIN terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.text('Atur PIN'), findsOneWidget);
      await cancelPin(tester);
      await done;
    });

    for (final (name, status, code, msg) in [
      (
        'masih ada pengajuan menunggu (400): "pinjaman" bukan "PIN"',
        400,
        'BAD_REQUEST',
        "Anda masih memiliki pengajuan pinjaman yang berstatus 'Menunggu Persetujuan'.",
      ),
      (
        'status bukan Aktif (403)',
        403,
        'FORBIDDEN',
        "Pengajuan pinjaman gagal. Status keanggotaan Anda saat ini adalah 'Menunggu Verifikasi'.",
      ),
    ]) {
      testWidgets('$name → toast pesan server, layar PIN ditutup', (
        tester,
      ) async {
        await pumpApp(tester);
        respond = (_) async => jsonResponse(status, {
          'error': {'code': code, 'message': msg},
        });
        final c = build();
        await confirmWithPin(tester, c);
        expect(pinScreen, findsNothing);
        expect(toasts.messages.single, contains(msg));
        expect(find.text('BERANDA'), findsNothing);
        await toasts.settle(tester);
      });
    }

    testWidgets('tanpa koneksi → toast, layar PIN ditutup, tidak crash', (
      tester,
    ) async {
      await pumpApp(tester);
      respond = (_) async => throw http.ClientException('putus');
      final c = build();
      await confirmWithPin(tester, c);
      expect(pinScreen, findsNothing);
      expect(toasts.toasts, hasLength(1));
      await toasts.settle(tester);
    });

    testWidgets('PIN tidak muncul di toast maupun pesan galat', (tester) async {
      await pumpApp(tester);
      respond = (_) async => jsonResponse(401, {
        'error': {
          'code': 'UNAUTHORIZED',
          'message': 'PIN yang dimasukkan salah.',
        },
      });
      final c = build();
      await confirmWithPin(tester, c, '987654');
      expect(toasts.messages.join(), isNot(contains('987654')));
      expect(find.textContaining('987654'), findsNothing);
    });

    testWidgets(
      'foto: tambah, hapus, batas 5, dibatalkan, dan gambar ditolak',
      (tester) async {
        await pumpApp(tester);
        var n = 0;
        Future<PickedImage?> Function(ImageSource) pick = (_) async =>
            _image('f${n++}.png');
        final c = build(pick: (s) => pick(s));

        for (var i = 0; i < 5; i++) {
          await c.addPhoto(ImageSource.gallery);
        }
        expect(c.photos.map((p) => p.filename), [
          'f0.png',
          'f1.png',
          'f2.png',
          'f3.png',
          'f4.png',
        ]);

        await c.addPhoto(ImageSource.camera); // ke-6 ditolak
        await tester.pump(); // toast dikirim asinkron
        expect(c.photos, hasLength(5));
        expect(toasts.messages.last, contains('Maksimal 5 foto'));

        c.removePhoto(1);
        c.removePhoto(99); // di luar jangkauan: diabaikan
        c.removePhoto(-1);
        expect(c.photos.map((p) => p.filename), [
          'f0.png',
          'f2.png',
          'f3.png',
          'f4.png',
        ]);

        pick = (_) async => null; // dibatalkan
        await c.addPhoto(ImageSource.gallery);
        expect(c.photos, hasLength(4));

        pick = (_) async =>
            throw const ImageValidationException('Ukuran file maksimal 10 MB');
        await c.addPhoto(ImageSource.gallery);
        await tester.pump(); // toast dikirim asinkron
        expect(c.photos, hasLength(4));
        expect(toasts.messages.last, contains('Ukuran file maksimal 10 MB'));
        await toasts.settle(tester);
      },
    );

    test('batas ukuran foto 10 MB sesuai server', () {
      expect(PhotoAttachmentMixin.maxPhotoBytes, 10 * 1024 * 1024);
    });
  });

  group('LoanApplySheet', () {
    late ToastRecorder toasts;
    late List<http.Request> requests;

    setUp(() {
      toasts = ToastRecorder();
      requests = [];
    });
    tearDown(() => toasts.dispose());

    Future<LoanApplyController> pumpSheet(
      WidgetTester tester, {
      double width = 320,
    }) async {
      tester.view.physicalSize = Size(width * 3, 700 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final api = buildApi(storage, (req) async {
        requests.add(req);
        return jsonResponse(201, {
          'data': {'uuid': 'x'},
        });
      });
      final c = Get.put(
        LoanApplyController(service: api.loan, simulation: _simulation()),
      );
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: LoanApplySheet(controller: c),
            ),
          ),
          getPages: [
            GetPage(
              name: '/home',
              page: () => const Scaffold(body: Text('BERANDA')),
            ),
            pinEntryPage(),
          ],
        ),
      );
      return c;
    }

    testWidgets(
      'menampilkan ringkasan pengajuan; layar sempit tanpa overflow',
      (tester) async {
        await pumpSheet(tester);
        expect(find.text('Konfirmasi pengajuan'), findsOneWidget);
        expect(find.text('Pinjaman Reguler'), findsOneWidget);
        expect(find.text('Rp. 12.000.000'), findsOneWidget);
        expect(find.text('12 bulan'), findsOneWidget);
        expect(find.text('Rp. 1.120.000'), findsOneWidget);
        expect(find.text('Rp. 11.880.000'), findsOneWidget);
        expect(find.text('Jumlah pinjaman'), findsOneWidget); // angka utama
        expect(find.text('Lanjutkan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('lembar tanpa kolom PIN; Lanjutkan membuka layar PIN tanpa request', (
      tester,
    ) async {
      await pumpSheet(tester);
      expect(find.byType(TextField), findsOneWidget); // hanya tujuan
      await tester.ensureVisible(find.text('Lanjutkan'));
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(pinScreen, findsOneWidget);
      expect(requests, isEmpty);
      await cancelPin(tester);
    });

    testWidgets(
      'foto yang ditambah tampil sebagai kotak kecil dan bisa dihapus',
      (tester) async {
        final c = await pumpSheet(tester);
        expect(find.byType(Image), findsNothing);
        c.photos.add(_image('a.png'));
        await tester.pump();
        expect(find.byType(Image), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close).last);
        await tester.pump();
        expect(c.photos, isEmpty);
      },
    );

    testWidgets('Lanjutkan → PIN benar → request terkirim, ke beranda', (
      tester,
    ) async {
      await pumpSheet(tester);
      await tester.ensureVisible(find.text('Lanjutkan'));
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await enterPin(tester, '123456');
      expect(requests, hasLength(1));
      expect(find.text('BERANDA'), findsOneWidget);
      await toasts.settle(tester);
    });
  });

  group('ApiException tak dikenal dari pengajuan', () {
    test('ApiException.isUnauthorized hanya untuk status 401', () {
      expect(
        ApiException(message: 'x', statusCode: 401).isUnauthorized,
        isTrue,
      );
      expect(
        ApiException(message: 'x', statusCode: 403).isUnauthorized,
        isFalse,
      );
    });
  });
}
