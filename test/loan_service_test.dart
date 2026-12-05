import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/modules/loan/dto/pengajuan_pinjaman_dto.dart';
import 'package:koperasi/app/modules/loan/dto/simulasi_pinjaman_dto.dart';
import 'package:koperasi/app/modules/loan/models/loan_application.dart';
import 'package:koperasi/app/modules/loan/models/loan_product.dart';
import 'package:koperasi/app/modules/loan/models/loan_simulation.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

const _uuid = 'b0000000-0000-4000-8000-000000000001';

/// Produk persis seperti contoh di Postman.
Map<String, dynamic> productJson({
  String? uuid = _uuid,
  String name = 'Pinjaman Reguler',
  String type = 'Flat',
  Object? min = 1000000,
  Object? max = 50000000,
  Object? tenorMax = 36,
}) => {
  'uuid': uuid,
  'nama_produk': name,
  'suku_bunga_tahunan': 12,
  'tipe_bunga': type,
  'persen_biaya_admin': 1,
  'plafon_min': min,
  'plafon_max': max,
  'tenor_max_bulan': tenorMax,
};

/// Respons simulasi Flat 12.000.000 / 12 bulan / 12% / admin 1%.
Map<String, dynamic> simulationJson() => {
  'success': true,
  'data': {
    'produk': productJson(),
    'simulasi': {
      'nominal_pinjaman': 12000000,
      'tenor_bulan': 12,
      'biaya_admin': 120000,
      'dana_diterima': 11880000,
      'angsuran_per_bulan': 1120000,
      'total_bunga': 1440000,
      'total_pembayaran': 13440000,
    },
    'jadwal_angsuran': [
      for (var m = 1; m <= 12; m++)
        {
          'bulan': m,
          'angsuran': 1120000,
          'pokok': 1000000,
          'bunga': 120000,
          'sisa_pinjaman': 12000000 - m * 1000000,
        },
    ],
  },
};

ApiFile _photo(String name) => ApiFile(
  field: 'dokumen',
  bytes: Uint8List.fromList([137, 80, 78, 71]),
  filename: name,
);

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 'tok', refreshToken: 'r');
  });

  group('LoanProduct', () {
    test('tryParse: contoh Postman → aturan produk lengkap', () {
      final p = LoanProduct.tryParse(productJson())!;
      expect(p.uuid, _uuid);
      expect(p.name, 'Pinjaman Reguler');
      expect(p.interestType, InterestType.flat);
      expect(p.annualRatePercent, 12);
      expect(p.adminFeePercent, 1);
      expect(p.minAmount, 1000000);
      expect(p.maxAmount, 50000000);
      expect(p.tenors, [3, 6, 12, 24, 36]);
    });

    test('tipe bunga selain Flat → efektif; huruf besar/kecil diabaikan', () {
      expect(
        LoanProduct.tryParse(productJson(type: 'Efektif'))!.interestType,
        InterestType.effective,
      );
      expect(
        LoanProduct.tryParse(productJson(type: ' flat '))!.interestType,
        InterestType.flat,
      );
      expect(
        LoanProduct.tryParse(productJson(type: 'apa saja'))!.interestType,
        InterestType.effective,
      );
    });

    test('angka berbentuk teks atau desimal dibaca; plafon dibulatkan', () {
      final p = LoanProduct.tryParse(
        productJson(min: '500000.00', max: 5000000.4, tenorMax: '12'),
      )!;
      expect(p.minAmount, 500000);
      expect(p.maxAmount, 5000000);
      expect(p.tenors, [3, 6, 12]);
    });

    test('data inti tidak lengkap / tidak masuk akal → null (tidak crash)', () {
      expect(LoanProduct.tryParse({}), isNull);
      expect(LoanProduct.tryParse(productJson(uuid: null)), isNull);
      expect(LoanProduct.tryParse(productJson(name: '  ')), isNull);
      expect(LoanProduct.tryParse(productJson(min: null)), isNull);
      expect(LoanProduct.tryParse(productJson(max: 'abc')), isNull);
      expect(
        LoanProduct.tryParse(productJson(min: 5000000, max: 1000000)),
        isNull,
        reason: 'plafon terbalik',
      );
      expect(LoanProduct.tryParse(productJson(tenorMax: 0)), isNull);
      expect(LoanProduct.tryParse(productJson(tenorMax: null)), isNull);
    });

    test('tenorsFor: batas tenor maksimum', () {
      expect(LoanProduct.tenorsFor(2), [
        2,
      ], reason: 'lebih kecil dari semua tenor standar');
      expect(LoanProduct.tenorsFor(3), [3]);
      expect(LoanProduct.tenorsFor(7), [3, 6]);
      expect(LoanProduct.tenorsFor(240), [3, 6, 12, 24, 36]);
      expect(LoanProduct.tenorsFor(0), isEmpty);
      expect(LoanProduct.tenorsFor(-5), isEmpty);
      expect(LoanProduct.tenorsFor(null), isEmpty);
    });

    test('validateAmount: pas di batas valid, di luar batas ada pesan', () {
      final p = LoanProduct.tryParse(productJson())!;
      String fmt(int v) => 'Rp$v';
      expect(p.validateAmount(1000000, fmt), isNull);
      expect(p.validateAmount(50000000, fmt), isNull);
      expect(p.validateAmount(999999, fmt), 'Minimal Rp1000000');
      expect(p.validateAmount(50000001, fmt), 'Maksimal Rp50000000');
    });
  });

  group('LoanSimulation.tryParse', () {
    final product = LoanProduct.tryParse(productJson())!;

    test(
      'respons simulasi → angka server dibulatkan, rincian bulan pertama dari jadwal',
      () {
        final s = LoanSimulation.tryParse(
          product,
          simulationJson()['data'] as Map<String, dynamic>,
        )!;
        expect(s.principal, 12000000);
        expect(s.tenorMonths, 12);
        expect(s.monthlyInstallment, 1120000);
        expect(s.adminFee, 120000);
        expect(s.netDisbursed, 11880000);
        expect(s.totalInterest, 1440000);
        expect(s.totalPayment, 13440000);
        expect(s.installmentPrincipal, 1000000);
        expect(s.installmentInterest, 120000);
        expect(s.payrollDeduction, 1120000);
        expect(s.schedule, hasLength(12));
        expect(s.schedule.last.remaining, 0);
        expect(identical(s.product, product), isTrue);
      },
    );

    test('nilai desimal dari server dibulatkan ke rupiah', () {
      final data = {
        'simulasi': {
          'nominal_pinjaman': 5000000,
          'tenor_bulan': 6,
          'biaya_admin': 25000.4,
          'dana_diterima': 4974999.6,
          'angsuran_per_bulan': 868055.56,
          'total_bunga': 208333.36,
          'total_pembayaran': 5208333.36,
        },
      };
      final s = LoanSimulation.tryParse(product, data)!;
      expect(s.monthlyInstallment, 868056);
      expect(s.adminFee, 25000);
      expect(s.netDisbursed, 4975000);
      expect(s.schedule, isEmpty);
      expect(
        s.payrollDeduction,
        868056,
        reason: 'tanpa jadwal → angsuran bulanan',
      );
      expect(
        s.installmentPrincipal + s.installmentInterest,
        s.monthlyInstallment,
      );
    });

    test('angka inti tidak ada atau bukan objek → null', () {
      expect(LoanSimulation.tryParse(product, {}), isNull);
      expect(LoanSimulation.tryParse(product, {'simulasi': 'x'}), isNull);
      expect(
        LoanSimulation.tryParse(product, {
          'simulasi': {'tenor_bulan': 6},
        }),
        isNull,
      );
    });

    test('baris jadwal rusak dilewati', () {
      final data =
          jsonDecode(jsonEncode(simulationJson()['data']))
              as Map<String, dynamic>;
      (data['jadwal_angsuran'] as List)
        ..insert(0, {'bulan': 'x'})
        ..add('bukan objek');
      final s = LoanSimulation.tryParse(product, data)!;
      expect(s.schedule, hasLength(12));
    });
  });

  group('LoanApplication.fromJson', () {
    test('contoh Postman dibaca', () {
      final a = LoanApplication.fromJson({
        'uuid': '2e348ca9',
        'nominal_pinjaman': 3000000,
        'tenor_bulan': 6,
        'biaya_admin': 30000,
        'dana_diterima': 2970000,
        'angsuran_per_bulan': 530000,
        'tujuan_pinjaman': 'Modal usaha',
        'status_pengajuan': 'Menunggu Persetujuan',
        'tanggal_pengajuan': '2026-10-27 20:21:10',
      });
      expect(a.uuid, '2e348ca9');
      expect(a.tenorBulan, 6);
      expect(a.statusPengajuan, 'Menunggu Persetujuan');
      expect(a.tanggalPengajuan, DateTime(2026, 10, 27, 20, 21, 10));
    });

    test('kosong / tipe aneh tidak crash', () {
      final a = LoanApplication.fromJson({
        'nominal_pinjaman': 'abc',
        'tujuan_pinjaman': '  ',
      });
      expect(a.nominalPinjaman, isNull);
      expect(a.tujuanPinjaman, isNull);
      expect(LoanApplication.fromJson({}).uuid, isNull);
    });
  });

  group('DTO', () {
    test('SimulasiPinjamanDto: nama field API dan tipe angka', () {
      const dto = SimulasiPinjamanDto(
        produkUuid: _uuid,
        nominal: 5000000,
        tenorBulan: 12,
      );
      expect(dto.toJson(), {
        'produk_pinjaman_uuid': _uuid,
        'nominal_pinjaman': 5000000,
        'tenor_bulan': 12,
      });
    });

    test('PengajuanPinjamanDto: semua field wajib + tujuan dipangkas', () {
      const dto = PengajuanPinjamanDto(
        produkUuid: _uuid,
        nominal: 3000000,
        tenorBulan: 6,
        pin: '123456',
        tujuan: '  Modal usaha  ',
      );
      expect(dto.toFields(), {
        'produk_pinjaman_uuid': _uuid,
        'nominal_pinjaman': '3000000',
        'tenor_bulan': '6',
        'pin': '123456',
        'tujuan_pinjaman': 'Modal usaha',
      });
      expect(dto.files, isEmpty);
    });

    test('tujuan kosong / spasi / null tidak dikirim', () {
      for (final t in [null, '', '   ']) {
        final dto = PengajuanPinjamanDto(
          produkUuid: _uuid,
          nominal: 1,
          tenorBulan: 1,
          pin: '123456',
          tujuan: t,
        );
        expect(
          dto.toFields().containsKey('tujuan_pinjaman'),
          isFalse,
          reason: 'tujuan=$t',
        );
      }
    });

    test('dokumen diteruskan sebagai files', () {
      final dto = PengajuanPinjamanDto(
        produkUuid: _uuid,
        nominal: 1,
        tenorBulan: 1,
        pin: '123456',
        dokumen: [_photo('a.png'), _photo('b.png')],
      );
      expect(dto.files.map((f) => f.filename), ['a.png', 'b.png']);
      expect(PengajuanPinjamanDto.maxDokumen, 5);
      expect(PengajuanPinjamanDto.maxTujuanLength, 1000);
    });
  });

  group('LoanService.getProducts', () {
    test('GET /produk-pinjaman dengan token; produk rusak dibuang', () async {
      late Uri url;
      String? auth;
      final api = buildApi(storage, (http.Request req) async {
        url = req.url;
        auth = req.headers['Authorization'];
        return jsonResponse(200, {
          'data': [
            productJson(),
            productJson(uuid: null, name: 'Rusak'),
            productJson(
              uuid: 'u2',
              name: 'Darurat',
              type: 'Efektif',
              tenorMax: 12,
            ),
          ],
          'meta': null,
        });
      });
      final products = await api.loan.getProducts();
      expect(url.path, '/api/v1/produk-pinjaman');
      expect(url.queryParameters, {'page': '1', 'limit': '50'});
      expect(auth, 'Bearer tok');
      expect(products.map((p) => p.name), ['Pinjaman Reguler', 'Darurat']);
      expect(products.last.tenors, [3, 6, 12]);
    });

    test('mengambil semua halaman', () async {
      final pages = <String>[];
      final api = buildApi(storage, (req) async {
        final page = int.parse(req.url.queryParameters['page']!);
        pages.add('$page');
        return jsonResponse(200, {
          'data': [productJson(uuid: 'u$page', name: 'P$page')],
          'meta': {'total': 2, 'page': page, 'limit': 50, 'totalPages': 2},
        });
      });
      expect((await api.loan.getProducts()).map((p) => p.name), ['P1', 'P2']);
      expect(pages, ['1', '2']);
    });

    test('data kosong / null → daftar kosong', () async {
      expect(
        await buildApi(
          storage,
          (_) async => jsonResponse(200, {'data': []}),
        ).loan.getProducts(),
        isEmpty,
      );
      expect(
        await buildApi(
          storage,
          (_) async => jsonResponse(200, {'data': null}),
        ).loan.getProducts(),
        isEmpty,
      );
    });

    test('error server dilempar sebagai ApiException', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(500, {
          'error': {'code': 'X', 'message': 'Server error'},
        }),
      );
      await expectLater(
        api.loan.getProducts(),
        throwsA(
          isA<ApiException>().having((e) => e.message, 'm', 'Server error'),
        ),
      );
    });
  });

  group('LoanService.simulate', () {
    final product = LoanProduct.tryParse(productJson())!;
    const dto = SimulasiPinjamanDto(
      produkUuid: _uuid,
      nominal: 12000000,
      tenorBulan: 12,
    );

    test('POST /pinjaman/simulasi: body JSON, token, hasil diparse', () async {
      late http.Request seen;
      final api = buildApi(storage, (http.Request req) async {
        seen = req;
        return jsonResponse(200, simulationJson());
      });
      final s = await api.loan.simulate(product, dto);
      expect(seen.method, 'POST');
      expect(seen.url.path, '/api/v1/pinjaman/simulasi');
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(seen.body), {
        'produk_pinjaman_uuid': _uuid,
        'nominal_pinjaman': 12000000,
        'tenor_bulan': 12,
      });
      expect(s.monthlyInstallment, 1120000);
    });

    test(
      'di luar plafon (400) dan produk tidak ada (404) → ApiException dengan pesan server',
      () async {
        for (final (code, msg) in [
          (
            400,
            'Nominal pinjaman harus berada di antara Rp 1.000.000 dan Rp 50.000.000.',
          ),
          (404, 'Produk pinjaman tidak ditemukan.'),
        ]) {
          final api = buildApi(
            storage,
            (_) async => jsonResponse(code, {
              'error': {'code': 'X', 'message': msg},
            }),
          );
          await expectLater(
            api.loan.simulate(product, dto),
            throwsA(
              isA<ApiException>()
                  .having((e) => e.statusCode, 'status', code)
                  .having((e) => e.message, 'm', msg),
            ),
          );
        }
      },
    );

    test(
      'respons tanpa angka simulasi → INVALID_RESPONSE, bukan crash',
      () async {
        final api = buildApi(
          storage,
          (_) async => jsonResponse(200, {
            'data': {'produk': {}},
          }),
        );
        await expectLater(
          api.loan.simulate(product, dto),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              'INVALID_RESPONSE',
            ),
          ),
        );
      },
    );

    test('tanpa koneksi → ApiException NO_CONNECTION', () async {
      final api = buildApi(
        storage,
        (_) async => throw http.ClientException('putus'),
      );
      await expectLater(
        api.loan.simulate(product, dto),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'NO_CONNECTION'),
        ),
      );
    });
  });

  group('LoanService.submit', () {
    PengajuanPinjamanDto dto({
      List<ApiFile> dokumen = const [],
      String? tujuan = 'DP Motor PRC',
    }) => PengajuanPinjamanDto(
      produkUuid: _uuid,
      nominal: 3000000,
      tenorBulan: 6,
      pin: '123456',
      tujuan: tujuan,
      dokumen: dokumen,
    );

    const okBody = {
      'success': true,
      'data': {
        'uuid': '2e348ca9',
        'nominal_pinjaman': 3000000,
        'tenor_bulan': 6,
        'status_pengajuan': 'Menunggu Persetujuan',
      },
    };

    test(
      'POST multipart: field teks, PIN, tujuan, dan foto bernama dokumen',
      () async {
        late http.Request seen;
        final api = buildApi(storage, (http.Request req) async {
          seen = req;
          return jsonResponse(201, Map<String, dynamic>.from(okBody));
        });
        final result = await api.loan.submit(
          dto(dokumen: [_photo('ktp.png'), _photo('slip.png')]),
        );
        final body = utf8.decode(seen.bodyBytes, allowMalformed: true);
        expect(seen.method, 'POST');
        expect(seen.url.path, '/api/v1/pinjaman/pengajuan');
        expect(seen.headers['Authorization'], 'Bearer tok');
        expect(seen.headers['content-type'], startsWith('multipart/form-data'));
        for (final field in [
          'produk_pinjaman_uuid',
          'nominal_pinjaman',
          'tenor_bulan',
          'tujuan_pinjaman',
          'pin',
        ]) {
          expect(body, contains('name="$field"'), reason: field);
        }
        expect(body, contains('3000000'));
        expect(body, contains('DP Motor PRC'));
        expect(body, contains('name="dokumen"; filename="ktp.png"'));
        expect(body, contains('name="dokumen"; filename="slip.png"'));
        expect(body.toLowerCase(), contains('content-type: image/png'));
        expect(result.uuid, '2e348ca9');
        expect(result.statusPengajuan, 'Menunggu Persetujuan');
      },
    );

    test('tanpa foto dan tanpa tujuan: field opsional tidak dikirim', () async {
      late String body;
      final api = buildApi(storage, (req) async {
        body = utf8.decode(req.bodyBytes, allowMalformed: true);
        return jsonResponse(201, Map<String, dynamic>.from(okBody));
      });
      await api.loan.submit(dto(tujuan: null));
      expect(body, isNot(contains('tujuan_pinjaman')));
      expect(body, isNot(contains('name="dokumen"')));
    });

    test(
      'galat server dipetakan: 401 PIN salah, 400 PIN belum diatur / masih ada pengajuan, 403 bukan Aktif',
      () async {
        for (final (code, msg) in [
          (401, 'PIN yang dimasukkan salah.'),
          (400, 'PIN belum diatur. Silakan atur PIN terlebih dahulu.'),
          (
            400,
            "Anda masih memiliki pengajuan pinjaman yang berstatus 'Menunggu Persetujuan'.",
          ),
          (
            403,
            "Pengajuan pinjaman gagal. Status keanggotaan Anda saat ini adalah 'Menunggu Verifikasi'.",
          ),
        ]) {
          final api = buildApi(
            storage,
            (_) async => jsonResponse(code, {
              'error': {'code': 'X', 'message': msg},
            }),
          );
          await expectLater(
            api.loan.submit(dto()),
            throwsA(
              isA<ApiException>()
                  .having((e) => e.statusCode, 'status', code)
                  .having((e) => e.message, 'm', msg),
            ),
            reason: msg,
          );
        }
      },
    );

    test('validasi server (400) menyertakan galat per field', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(400, {
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Data yang dikirimkan tidak valid',
            'details': [
              {'field': 'pin', 'message': 'PIN harus terdiri dari 6 digit.'},
            ],
          },
        }),
      );
      await expectLater(
        api.loan.submit(dto()),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors['pin'],
            'pin',
            'PIN harus terdiri dari 6 digit.',
          ),
        ),
      );
    });

    test('timeout / tanpa koneksi → ApiException', () async {
      final api = buildApi(
        storage,
        (_) async => throw http.ClientException('putus'),
      );
      await expectLater(
        api.loan.submit(dto()),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'NO_CONNECTION'),
        ),
      );
    });
  });
}
