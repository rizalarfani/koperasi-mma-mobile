import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/utils/app_utils.dart';
import 'package:koperasi/app/modules/home/models/saldo_simpanan.dart';
import 'package:koperasi/app/modules/home/models/transaksi_simpanan.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

/// Contoh respons `GET /simpanan/saldo` dari Postman (dua kategori).
const _saldoPostman = {
  'data': [
    {'uuid': 'u1', 'jenis_simpanan': 'Wajib', 'saldo': 50000, 'created_at': '2026-09-29 11:13:19', 'updated_at': '2026-09-29 11:13:19'},
    {'uuid': 'u2', 'jenis_simpanan': 'Sukarela', 'saldo': 100000, 'created_at': '2026-09-29 11:24:45', 'updated_at': '2026-09-30 08:00:00'},
  ],
  'meta': {'total_saldo': 150000, 'jumlah_jenis': 2},
};

Map<String, dynamic> _trx(String nama, String jenis, num nominal,
        {String status = 'Berhasil', String at = '2026-10-15 14:22:02'}) =>
    {
      'uuid': 'id-$nama',
      'jenis_simpanan': 'Sukarela',
      'nama_simpanan': nama,
      'jenis_transaksi': jenis,
      'nominal': nominal,
      'metode_pembayaran': 'Potong Gaji',
      'status': status,
      'created_at': at,
    };

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });

  group('AppUtils.formatRupiah', () {
    test('format ribuan, pembulatan, null, negatif', () {
      expect(AppUtils.formatRupiah(0), 'Rp. 0');
      expect(AppUtils.formatRupiah(999), 'Rp. 999');
      expect(AppUtils.formatRupiah(1800000), 'Rp. 1.800.000');
      expect(AppUtils.formatRupiah(300000.0), 'Rp. 300.000');
      expect(AppUtils.formatRupiah(1234.6), 'Rp. 1.235');
      expect(AppUtils.formatRupiah(-50000), '-Rp. 50.000');
      expect(AppUtils.formatRupiah(null), '-');
    });
  });

  group('SaldoSummary', () {
    SaldoSummary parse(Map<String, dynamic> body) => SaldoSummary.fromJson(
        (body['data'] as List).cast<Map<String, dynamic>>(), body['meta'] as Map<String, dynamic>?);

    test('contoh Postman: total dari meta, Pokok tampil 0, urutan standar', () {
      final s = parse(Map<String, dynamic>.from(_saldoPostman));
      expect(s.total, 150000);
      expect(s.jumlahJenis, 2);
      expect(s.rows.map((r) => '${r.kategori}:${r.saldo}'), ['Pokok:0.0', 'Wajib:50000.0', 'Sukarela:100000.0']);
      expect(s.lastUpdated, DateTime(2026, 9, 30, 8));
      expect(s.isEmpty, isFalse);
    });

    test('data kosong → total 0, tiga baris 0, kosong', () {
      final s = parse({'data': <Object>[], 'meta': {'total_saldo': 0, 'jumlah_jenis': 0}});
      expect(s.total, 0);
      expect(s.rows, hasLength(3));
      expect(s.rows.every((r) => r.saldo == 0), isTrue);
      expect(s.isEmpty, isTrue);
      expect(s.lastUpdated, isNull);
    });

    test('tanpa meta → total dijumlahkan; kategori lain ikut; kategori sama digabung', () {
      final s = parse({
        'data': [
          {'jenis_simpanan': 'Pokok', 'saldo': '20000.50'},
          {'jenis_simpanan': 'Pokok', 'saldo': 100},
          {'jenis_simpanan': 'Haji', 'saldo': 5000},
          {'jenis_simpanan': null, 'saldo': 999}, // tanpa kategori → diabaikan di rincian
          {'jenis_simpanan': 'Wajib', 'saldo': null},
        ],
        'meta': null,
      });
      expect(s.totalSaldo, isNull);
      expect(s.total, closeTo(20000.5 + 100 + 5000 + 999, 0.001));
      expect(s.rows.map((r) => r.kategori), ['Pokok', 'Wajib', 'Sukarela', 'Haji']);
      expect(s.rows.first.saldo, closeTo(20100.5, 0.001));
    });
  });

  group('TransaksiSimpanan', () {
    test('parse contoh Postman', () {
      final t = TransaksiSimpanan.fromJson(_trx('Simpanan Hari Raya', 'Setor', 250000));
      expect(t.title, 'Simpanan Hari Raya');
      expect(t.isSetor, isTrue);
      expect(t.nominal, 250000);
      expect(t.createdAt, DateTime(2026, 10, 15, 14, 22, 2));
      expect(t.isDisplayable, isTrue);
    });

    test('isDisplayable: hanya Setor/Tarik bernilai, status Berhasil/kosong', () {
      expect(TransaksiSimpanan.fromJson(_trx('a', 'Tarik', 1)).isDisplayable, isTrue);
      expect(TransaksiSimpanan.fromJson(_trx('a', 'Setor', 1, status: 'berhasil')).isDisplayable, isTrue);
      expect(TransaksiSimpanan.fromJson(_trx('a', 'Setor', 1, status: 'Menunggu')).isDisplayable, isFalse);
      expect(TransaksiSimpanan.fromJson(_trx('a', 'Bagi Hasil', 1)).isDisplayable, isFalse);
      expect(const TransaksiSimpanan(jenisTransaksi: 'Setor').isDisplayable, isFalse); // tanpa nominal
      expect(const TransaksiSimpanan(jenisTransaksi: 'Setor', nominal: 5).isDisplayable, isTrue); // status hilang
    });

    test('title cadangan & JSON kosong tidak crash', () {
      expect(const TransaksiSimpanan(jenisSimpanan: 'Wajib').title, 'Wajib');
      expect(const TransaksiSimpanan().title, 'Simpanan');
      final t = TransaksiSimpanan.fromJson({'nominal': 'abc', 'jenis_transaksi': 5});
      expect(t.nominal, isNull);
      expect(t.isDisplayable, isFalse);
    });
  });

  group('SimpananService.getSaldo', () {
    test('kirim token ke /simpanan/saldo dan parse contoh Postman', () async {
      String? auth;
      late Uri url;
      final api = buildApi(storage, (http.Request req) async {
        auth = req.headers['Authorization'];
        url = req.url;
        return jsonResponse(200, Map<String, dynamic>.from(_saldoPostman));
      });
      final s = await api.simpanan.getSaldo();
      expect(url.path, '/api/v1/simpanan/saldo');
      expect(auth, 'Bearer t');
      expect(s.total, 150000);
    });

    test('data kosong / null tidak crash', () async {
      expect((await buildApi(storage, (_) async => jsonResponse(200, {'data': [], 'meta': {'total_saldo': 0}})).simpanan.getSaldo()).total, 0);
      expect((await buildApi(storage, (_) async => jsonResponse(200, {'data': null})).simpanan.getSaldo()).isEmpty, isTrue);
    });
  });

  group('SimpananService.getRiwayatSimpanan', () {
    test('meminta urutan terbaru + limit, parse item & meta', () async {
      late Uri url;
      final api = buildApi(storage, (http.Request req) async {
        url = req.url;
        return jsonResponse(200, {
          'data': [_trx('A', 'Setor', 1000)],
          'meta': {'total': 8, 'page': 1, 'limit': 5, 'totalPages': 2},
        });
      });
      final r = await api.simpanan.getRiwayatSimpanan(limit: 5);
      expect(url.path, '/api/v1/simpanan/riwayat');
      expect(url.queryParameters, {'page': '1', 'limit': '5', 'sortBy': 'created_at', 'sortOrder': 'desc'});
      expect(r.items.single.title, 'A');
      expect(r.meta?.hasNext, isTrue);
    });

    test('server menolak parameter urutan (400 validasi) → diulang tanpa urutan', () async {
      final queries = <Map<String, String>>[];
      final api = buildApi(storage, (req) async {
        queries.add(req.url.queryParameters);
        if (req.url.queryParameters.containsKey('sortBy')) {
          return jsonResponse(400, {
            'error': {'code': 'VALIDATION_ERROR', 'message': 'Data yang dikirimkan tidak valid',
              'details': [{'field': 'sortBy', 'message': 'tidak dikenal'}]}
          });
        }
        return jsonResponse(200, {'data': [_trx('B', 'Tarik', 5)], 'meta': null});
      });
      final r = await api.simpanan.getRiwayatSimpanan();
      expect(queries, hasLength(2));
      expect(queries.last.containsKey('sortBy'), isFalse);
      expect(r.items.single.isTarik, isTrue);
    });

    test('error server lain tidak diulang', () async {
      var calls = 0;
      final api = buildApi(storage, (_) async {
        calls++;
        return jsonResponse(500, {'error': {'code': 'X', 'message': 'Server error'}});
      });
      await expectLater(api.simpanan.getRiwayatSimpanan(), throwsA(isA<ApiException>()));
      expect(calls, 1);
    });
  });
}
