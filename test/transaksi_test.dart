import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/utils/app_utils.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/home/models/saldo_simpanan.dart';
import 'package:koperasi/app/modules/home/models/transaksi_simpanan.dart';
import 'package:koperasi/app/modules/loan/models/loan_record.dart';
import 'package:koperasi/app/modules/simpanan/controllers/simpanan_controller.dart';
import 'package:koperasi/app/modules/simpanan/controllers/simpanan_detail_controller.dart';
import 'package:koperasi/app/modules/transaksi/controllers/transaksi_controller.dart';
import 'package:koperasi/app/modules/transaksi/models/transaksi_item.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'loan_record_test.dart' show installmentJson, loanJson;

Map<String, dynamic> trxJson(
  String id,
  String jenis,
  num nominal,
  String at, {
  String status = 'Berhasil',
  String kategori = 'Sukarela',
}) => {
  'uuid': id,
  'jenis_simpanan': kategori,
  'nama_simpanan': 'Simpanan $kategori',
  'jenis_transaksi': jenis,
  'nominal': nominal,
  'metode_pembayaran': 'Transfer',
  'status': status,
  'created_at': at,
  'updated_at': at,
};

http.Response page(
  List<Map<String, dynamic>> data, {
  int page = 1,
  int totalPages = 1,
}) => jsonResponse(200, {
  'data': data,
  'meta': {
    'total': data.length,
    'page': page,
    'limit': 20,
    'totalPages': totalPages,
  },
});

void main() {
  late SessionStorage storage;
  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });

  group('TransaksiItem', () {
    test('setor: masuk, tanda +, judul dan metode dari mutasi', () {
      final item = TransaksiItem.fromSimpanan(
        TransaksiSimpanan.fromJson(
          trxJson('t1', 'Setor', 100000, '2026-11-02 08:00:00'),
        ),
      );
      expect(item.kind, TransaksiKind.setor);
      expect(item.isIncoming, isTrue);
      expect(item.sign, '+');
      expect(item.title, 'Simpanan Sukarela');
      expect(item.subtitle, 'Transfer');
      expect(item.nominal, 100000);
      expect(item.reference, 't1');
    });

    test('tarik: keluar, tanda -', () {
      final item = TransaksiItem.fromSimpanan(
        TransaksiSimpanan.fromJson(
          trxJson('t2', 'Tarik', 5, '2026-11-02 08:00:00'),
        ),
      );
      expect(item.kind, TransaksiKind.tarik);
      expect(item.sign, '-');
    });

    test('status sukses: kosong, Berhasil, Lunas; lainnya tidak', () {
      TransaksiItem withStatus(String? s) => TransaksiItem(
        kind: TransaksiKind.setor,
        title: 't',
        subtitle: 's',
        status: s,
      );
      expect(withStatus(null).isSuccess, isTrue);
      expect(withStatus('').isSuccess, isTrue);
      expect(withStatus(' berhasil ').isSuccess, isTrue);
      expect(withStatus('Lunas').isSuccess, isTrue);
      expect(withStatus('Gagal').isSuccess, isFalse);
      expect(withStatus('Menunggu').isSuccess, isFalse);
    });

    test(
      'mutasi tanpa metode dan nama: subtitle jatuh ke kategori lalu "Simpanan"',
      () {
        final noMetode = TransaksiItem.fromSimpanan(
          const TransaksiSimpanan(
            jenisTransaksi: 'Setor',
            jenisSimpanan: 'Pokok',
          ),
        );
        expect(noMetode.subtitle, 'Pokok');
        expect(noMetode.title, 'Pokok');
        final bare = TransaksiItem.fromSimpanan(
          const TransaksiSimpanan(jenisTransaksi: 'Setor'),
        );
        expect(bare.subtitle, 'Simpanan');
        expect(bare.title, 'Simpanan');
      },
    );

    test('angsuran: judul tetap, ke-n, tanggal bayar sebagai tanggal', () {
      final loan = LoanRecord.fromJson(loanJson());
      final a = LoanInstallment.fromJson(
        installmentJson(
          2,
          status: 'Lunas',
          due: '2026-12-20',
          paidAt: '2026-12-18 10:00:00',
        ),
      );
      final item = TransaksiItem.fromInstallment(loan, a);
      expect(item.kind, TransaksiKind.angsuran);
      expect(item.title, 'Angsuran Pinjaman');
      expect(item.subtitle, 'Angsuran ke-2');
      expect(item.date, DateTime(2026, 12, 18, 10));
      expect(item.nominal, 1050000);
      expect(item.sign, '-');
      expect(item.isSuccess, isTrue);
    });

    test('angsuran tanpa tenor dan bulan: subtitle aman', () {
      final item = TransaksiItem.fromInstallment(
        const LoanRecord(),
        const LoanInstallment(),
      );
      expect(item.subtitle, 'Angsuran ke--');
      expect(item.date, isNull);
    });
  });

  group('groupByMonth', () {
    TransaksiItem at(DateTime? d) => TransaksiItem(
      kind: TransaksiKind.setor,
      title: 't',
      subtitle: 's',
      date: d,
    );

    test('mengelompokkan per bulan berurutan dan mempertahankan urutan', () {
      final groups = groupByMonth([
        at(DateTime(2026, 11, 20)),
        at(DateTime(2026, 11, 2)),
        at(DateTime(2026, 10, 30)),
        at(DateTime(2025, 10, 1)), // bulan sama, tahun beda → kelompok baru
      ]);
      expect(groups, hasLength(3));
      expect(groups[0].items, hasLength(2));
      expect(groups[0].month, DateTime(2026, 11));
      expect(groups[1].month, DateTime(2026, 10));
      expect(groups[2].month, DateTime(2025, 10));
    });

    test('tanpa tanggal masuk kelompok terakhir', () {
      final groups = groupByMonth([
        at(null),
        at(DateTime(2026, 11, 1)),
        at(null),
      ]);
      expect(groups.last.month, isNull);
      expect(groups.last.items, hasLength(2));
      expect(groups.first.month, DateTime(2026, 11));
    });

    test('kosong → tanpa kelompok', () {
      expect(groupByMonth([]), isEmpty);
    });
  });

  group('AppUtils tanggal', () {
    test('formatDateTime', () {
      expect(
        AppUtils.formatDateTime(DateTime(2026, 9, 7, 9, 5)),
        '7 Sep 2026, 09:05',
      );
      expect(AppUtils.formatDateTime(null), '-');
    });

    test('formatMonthYear', () {
      expect(AppUtils.formatMonthYear(DateTime(2026, 1, 15)), 'Januari 2026');
      expect(AppUtils.formatMonthYear(DateTime(2026, 12, 1)), 'Desember 2026');
      expect(AppUtils.formatMonthYear(null), 'Tanggal tidak diketahui');
    });
  });

  group('SaldoSummary.rows: tanggal', () {
    test('createdAt paling awal dan updatedAt paling baru per kategori', () {
      final s = SaldoSummary.fromJson([
        {
          'jenis_simpanan': 'Pokok',
          'saldo': 1,
          'created_at': '2026-02-01 00:00:00',
          'updated_at': '2026-03-01 00:00:00',
        },
        {
          'jenis_simpanan': 'Pokok',
          'saldo': 2,
          'created_at': '2026-01-01 00:00:00',
          'updated_at': '2026-02-01 00:00:00',
        },
      ], null);
      final pokok = s.rows.firstWhere((r) => r.kategori == 'Pokok');
      expect(pokok.saldo, 3);
      expect(pokok.createdAt, DateTime(2026, 1, 1));
      expect(pokok.updatedAt, DateTime(2026, 3, 1));
      expect(s.rows.firstWhere((r) => r.kategori == 'Wajib').updatedAt, isNull);
    });
  });

  group('SimpananService.getRiwayatSimpanan: filter', () {
    test('mengirim jenis_simpanan dan jenis_transaksi bila diisi', () async {
      late http.Request seen;
      final api = buildApi(storage, (req) async {
        seen = req;
        return page([]);
      });
      await api.simpanan.getRiwayatSimpanan(
        jenisSimpanan: 'Wajib',
        jenisTransaksi: 'Tarik',
        page: 3,
        limit: 20,
      );
      final q = seen.url.queryParameters;
      expect(q['jenis_simpanan'], 'Wajib');
      expect(q['jenis_transaksi'], 'Tarik');
      expect(q['page'], '3');
      expect(q['limit'], '20');
    });

    test('tanpa filter → parameter tidak ikut terkirim', () async {
      late http.Request seen;
      final api = buildApi(storage, (req) async {
        seen = req;
        return page([]);
      });
      await api.simpanan.getRiwayatSimpanan();
      expect(seen.url.queryParameters.containsKey('jenis_simpanan'), isFalse);
      expect(seen.url.queryParameters.containsKey('jenis_transaksi'), isFalse);
    });
  });

  group('SimpananController', () {
    test('memuat saldo; porsi per jenis terhadap total', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, {
          'data': [
            {'jenis_simpanan': 'Pokok', 'saldo': 750000},
            {'jenis_simpanan': 'Sukarela', 'saldo': 250000},
          ],
          'meta': {'total_saldo': 1000000},
        }),
      );
      final c = SimpananController(simpanan: api.simpanan, session: api.sessionService());
      await c.load();
      expect(c.isLoading.value, isFalse);
      expect(c.error.value, isNull);
      final rows = {for (final r in c.saldo.value!.rows) r.kategori: r};
      expect(c.share(rows['Pokok']!), 0.75);
      expect(c.share(rows['Sukarela']!), 0.25);
      expect(c.share(rows['Wajib']!), 0);
    });

    test('saldo nol → porsi 0 (tanpa bagi nol)', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, {
          'data': [],
          'meta': {'total_saldo': 0},
        }),
      );
      final c = SimpananController(simpanan: api.simpanan, session: api.sessionService());
      await c.load();
      expect(c.share(c.saldo.value!.rows.first), 0);
    });

    test('galat server → pesan galat, saldo kosong, loading selesai', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(500, {
          'error': {'code': 'X', 'message': 'Server bermasalah'},
        }),
      );
      final c = SimpananController(simpanan: api.simpanan, session: api.sessionService());
      await c.load();
      expect(c.error.value, 'Server bermasalah');
      expect(c.saldo.value, isNull);
      expect(c.isLoading.value, isFalse);
    });

    test('galat lalu berhasil: pesan galat dibersihkan', () async {
      var fail = true;
      final api = buildApi(storage, (_) async {
        if (fail) {
          return jsonResponse(500, {
            'error': {'code': 'X', 'message': 'gagal'},
          });
        }
        return jsonResponse(200, {
          'data': [],
          'meta': {'total_saldo': 0},
        });
      });
      final c = SimpananController(simpanan: api.simpanan, session: api.sessionService());
      await c.load();
      fail = false;
      await c.load();
      expect(c.error.value, isNull);
      expect(c.saldo.value, isNotNull);
    });
  });

  group('SimpananDetailController', () {
    test(
      'memuat mutasi satu jenis lewat filter server, hanya Setor/Tarik',
      () async {
        late http.Request seen;
        final api = buildApi(storage, (req) async {
          seen = req;
          return page([
            trxJson(
              'a',
              'Setor',
              1000,
              '2026-11-02 08:00:00',
              kategori: 'Wajib',
            ),
            trxJson(
              'b',
              'Lainnya',
              1000,
              '2026-11-01 08:00:00',
              kategori: 'Wajib',
            ),
          ]);
        });
        final c = SimpananDetailController(
          service: api.simpanan,
          row: const SaldoRow('Wajib', 1000),
          share: 0.5,
        );
        await c.load();
        expect(seen.url.queryParameters['jenis_simpanan'], 'Wajib');
        expect(seen.url.queryParameters['limit'], '10');
        expect(c.mutasi.map((e) => e.reference), ['a']);
      },
    );

    test('Pokok dan Wajib tidak dapat ditarik; Sukarela dapat', () {
      bool can(String k) => SimpananDetailController(
        service: buildApi(storage, (_) async => page([])).simpanan,
        row: SaldoRow(k, 0),
        share: 0,
      ).canWithdraw;
      expect(can('Pokok'), isFalse);
      expect(can('wajib'), isFalse);
      expect(can('Sukarela'), isTrue);
    });

    test('galat → pesan galat dan daftar kosong', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(500, {
          'error': {'code': 'X', 'message': 'gagal muat'},
        }),
      );
      final c = SimpananDetailController(
        service: api.simpanan,
        row: const SaldoRow('Pokok', 0),
        share: 0,
      );
      await c.load();
      expect(c.error.value, 'gagal muat');
      expect(c.mutasi, isEmpty);
    });
  });

  group('TransaksiController', () {
    /// Router: mutasi per halaman, daftar pinjaman, dan detail pinjaman.
    Handler router({
      List<List<Map<String, dynamic>>>? pages,
      List<Map<String, dynamic>>? loans,
      Map<String, Map<String, dynamic>>? details,
      void Function(http.Request)? onRequest,
      int loanStatus = 200,
    }) {
      final mutasiPages = pages ?? [<Map<String, dynamic>>[]];
      return (req) async {
        onRequest?.call(req);
        final path = req.url.path;
        if (path.endsWith('/simpanan/riwayat')) {
          final p = int.parse(req.url.queryParameters['page'] ?? '1');
          return page(
            mutasiPages[p - 1],
            page: p,
            totalPages: mutasiPages.length,
          );
        }
        if (path.endsWith('/pembiayaan/riwayat')) return page([]);
        if (path.endsWith('/pinjaman/riwayat')) {
          if (loanStatus != 200) {
            return jsonResponse(loanStatus, {
              'error': {'code': 'X', 'message': 'Pinjaman gagal'},
            });
          }
          return page(loans ?? []);
        }
        final uuid = path.split('/').last;
        final d = details?[uuid];
        if (d == null) {
          return jsonResponse(404, {
            'error': {'code': 'X', 'message': 'tidak ada'},
          });
        }
        return jsonResponse(200, {'data': d});
      };
    }

    TransaksiController build(Handler h) {
      final api = buildApi(storage, h);
      return TransaksiController(
        simpanan: api.simpanan,
        loan: api.loan,
        pembiayaan: api.pembiayaan,
      );
    }

    final paidLoan = loanJson(
      angsuran: [
        installmentJson(
          1,
          status: 'Lunas',
          due: '2026-11-20',
          paidAt: '2026-11-18 10:30:00',
        ),
        installmentJson(2),
      ],
    );

    test(
      'menggabungkan mutasi dan angsuran lunas, terbaru lebih dulu',
      () async {
        final c = build(
          router(
            pages: [
              [
                trxJson('m1', 'Setor', 100000, '2026-11-20 09:00:00'),
                trxJson('m2', 'Tarik', 50000, '2026-11-10 09:00:00'),
              ],
            ],
            loans: [paidLoan],
            details: {'loan-1': paidLoan},
          ),
        );
        await c.load();
        expect(c.isLoading.value, isFalse);
        expect(c.items.map((e) => e.kind), [
          TransaksiKind.setor,
          TransaksiKind.angsuran,
          TransaksiKind.tarik,
        ]);
        expect(c.items[1].installment?.bulanKe, 1); // hanya yang lunas
      },
    );

    test(
      'angsuran belum lunas, atau lunas tanpa tanggal bayar, tidak ikut',
      () async {
        final loan = loanJson(
          angsuran: [
            installmentJson(1, status: 'Lunas', paidAt: null),
            installmentJson(2),
          ],
        );
        final c = build(router(loans: [loan], details: {'loan-1': loan}));
        await c.load();
        expect(c.items, isEmpty);
      },
    );

    test(
      'angsuran berstatus belum bayar tidak ikut walau ada tanggal bayar',
      () async {
        final loan = loanJson(
          angsuran: [
            installmentJson(
              1,
              status: 'Belum Bayar',
              paidAt: '2026-11-18 10:30:00',
            ),
          ],
        );
        final c = build(router(loans: [loan], details: {'loan-1': loan}));
        await c.load();
        expect(c.items, isEmpty);
      },
    );

    test(
      'pinjaman tanpa jadwal (ditolak/menunggu) tidak diambil detailnya',
      () async {
        final paths = <String>[];
        final waiting = loanJson(status: 'Menunggu Persetujuan');
        final c = build(
          router(loans: [waiting], onRequest: (r) => paths.add(r.url.path)),
        );
        await c.load();
        expect(paths.where((p) => p.endsWith('/loan-1')), isEmpty);
      },
    );

    test(
      'detail satu pinjaman gagal → dilewati, yang lain tetap tampil',
      () async {
        final ok = {...paidLoan, 'uuid': 'ok'};
        final bad = {...paidLoan, 'uuid': 'bad'};
        final c = build(router(loans: [bad, ok], details: {'ok': ok}));
        await c.load();
        expect(
          c.items.where((e) => e.kind == TransaksiKind.angsuran),
          hasLength(1),
        );
        expect(c.angsuranError.value, isNull);
      },
    );

    test('maksimal 10 pinjaman dicek angsurannya', () async {
      var detailCalls = 0;
      final loans = [
        for (var i = 0; i < 15; i++) {...paidLoan, 'uuid': 'l$i'},
      ];
      final c = build(
        router(
          loans: loans,
          details: {for (final l in loans) l['uuid'] as String: l},
          onRequest: (r) {
            if (RegExp(r'/pinjaman/riwayat/l\d+$').hasMatch(r.url.path)) {
              detailCalls++;
            }
          },
        ),
      );
      await c.load();
      expect(detailCalls, TransaksiController.maxLoansForInstallments);
    });

    test(
      'daftar pinjaman gagal: mutasi tetap tampil, galat angsuran tercatat',
      () async {
        final c = build(
          router(
            pages: [
              [trxJson('m1', 'Setor', 1, '2026-11-20 09:00:00')],
            ],
            loanStatus: 500,
          ),
        );
        await c.load();
        expect(c.items, hasLength(1));
        expect(c.error.value, isNull);
        expect(c.angsuranError.value, 'Pinjaman gagal');
      },
    );

    test('mutasi gagal dan kosong → galat utama', () async {
      final api = buildApi(storage, (req) async {
        if (req.url.path.endsWith('/simpanan/riwayat')) {
          return jsonResponse(500, {
            'error': {'code': 'X', 'message': 'Mutasi gagal'},
          });
        }
        return page([]);
      });
      final c = TransaksiController(
        simpanan: api.simpanan,
        loan: api.loan,
        pembiayaan: api.pembiayaan,
      );
      await c.load();
      expect(c.error.value, 'Mutasi gagal');
      expect(c.items, isEmpty);
      expect(c.isLoading.value, isFalse);
    });

    test('mutasi tanpa jenis Setor/Tarik dibuang', () async {
      final c = build(
        router(
          pages: [
            [
              trxJson('a', 'Setor', 1, '2026-11-20 09:00:00'),
              trxJson('b', 'Aneh', 1, '2026-11-19 09:00:00'),
            ],
          ],
        ),
      );
      await c.load();
      expect(c.items.map((e) => e.reference), ['a']);
    });

    test(
      'mutasi gagal/menunggu tetap ada (semua status ditampilkan)',
      () async {
        final c = build(
          router(
            pages: [
              [
                trxJson(
                  'a',
                  'Setor',
                  1,
                  '2026-11-20 09:00:00',
                  status: 'Gagal',
                ),
                trxJson(
                  'b',
                  'Setor',
                  1,
                  '2026-11-19 09:00:00',
                  status: 'Menunggu',
                ),
              ],
            ],
          ),
        );
        await c.load();
        expect(c.items.map((e) => e.isSuccess), [false, false]);
      },
    );

    group('filter', () {
      test(
        'Setoran/Penarikan menyaring di server dan tidak mengambil angsuran',
        () async {
          final requests = <http.Request>[];
          final c = build(router(onRequest: requests.add));
          await c.load();
          requests.clear();
          c.setFilter(TransaksiFilter.setoran);
          await pumpEventQueue();
          expect(
            requests.where((r) => r.url.path.endsWith('/pinjaman/riwayat')),
            isEmpty,
          );
          expect(
            requests.single.url.queryParameters['jenis_transaksi'],
            'Setor',
          );
          requests.clear();
          c.setFilter(TransaksiFilter.penarikan);
          await pumpEventQueue();
          expect(
            requests.single.url.queryParameters['jenis_transaksi'],
            'Tarik',
          );
        },
      );

      test('Angsuran: tidak mengambil mutasi, hanya angsuran', () async {
        final requests = <http.Request>[];
        final c = build(
          router(
            pages: [
              [trxJson('m1', 'Setor', 1, '2026-11-20 09:00:00')],
            ],
            loans: [paidLoan],
            details: {'loan-1': paidLoan},
            onRequest: requests.add,
          ),
        );
        await c.load();
        requests.clear();
        c.setFilter(TransaksiFilter.angsuran);
        await pumpEventQueue();
        expect(
          requests.where((r) => r.url.path.endsWith('/simpanan/riwayat')),
          isEmpty,
        );
        expect(c.items.map((e) => e.kind), [TransaksiKind.angsuran]);
      });

      test(
        'kembali ke Semua memakai angsuran yang sudah termuat (tanpa request ulang)',
        () async {
          final requests = <http.Request>[];
          final c = build(
            router(
              loans: [paidLoan],
              details: {'loan-1': paidLoan},
              onRequest: requests.add,
            ),
          );
          await c.load();
          c.setFilter(TransaksiFilter.setoran);
          await pumpEventQueue();
          requests.clear();
          c.setFilter(TransaksiFilter.semua);
          await pumpEventQueue();
          expect(
            requests.where((r) => r.url.path.contains('/pinjaman/')),
            isEmpty,
          );
        },
      );

      test('memilih filter yang sama tidak memuat ulang', () async {
        final requests = <http.Request>[];
        final c = build(router(onRequest: requests.add));
        await c.load();
        requests.clear();
        c.setFilter(TransaksiFilter.semua);
        await pumpEventQueue();
        expect(requests, isEmpty);
      });

      test('tarik-untuk-muat-ulang mengambil ulang angsuran', () async {
        final requests = <http.Request>[];
        final c = build(
          router(
            loans: [paidLoan],
            details: {'loan-1': paidLoan},
            onRequest: requests.add,
          ),
        );
        await c.load();
        requests.clear();
        await c.load(refresh: true);
        expect(
          requests.where((r) => r.url.path.endsWith('/pinjaman/riwayat')),
          hasLength(1),
        );
      });
    });

    group('paginasi', () {
      Handler twoPages() => router(
        pages: [
          [trxJson('p1', 'Setor', 1, '2026-11-20 09:00:00')],
          [trxJson('p2', 'Setor', 1, '2026-10-20 09:00:00')],
        ],
      );

      test('loadMore menambah halaman berikutnya sampai habis', () async {
        final c = build(twoPages());
        await c.load();
        expect(c.hasMore.value, isTrue);
        expect(c.items, hasLength(1));
        await c.loadMore();
        expect(c.items.map((e) => e.reference), ['p1', 'p2']);
        expect(c.hasMore.value, isFalse);
        await c.loadMore(); // tidak ada lagi → tanpa request
        expect(c.items, hasLength(2));
      });

      test('loadMore saat loadMore sedang berjalan diabaikan', () async {
        final calls = <int>[];
        final gate = Completer<void>();
        final base = twoPages();
        final c = build((req) async {
          final p = int.parse(req.url.queryParameters['page'] ?? '1');
          if (req.url.path.endsWith('/simpanan/riwayat')) calls.add(p);
          if (p == 2) await gate.future;
          return base(req);
        });
        await c.load();
        final first = c.loadMore();
        final second = c.loadMore();
        gate.complete();
        await Future.wait([first, second]);
        expect(calls.where((p) => p == 2), hasLength(1));
        expect(c.items, hasLength(2));
      });

      test(
        'halaman berikutnya gagal: daftar tetap, hasMore tetap agar bisa dicoba lagi',
        () async {
          var failPage2 = true;
          final base = twoPages();
          final c = build((req) async {
            if (failPage2 && req.url.queryParameters['page'] == '2') {
              return jsonResponse(500, {
                'error': {'code': 'X', 'message': 'gagal'},
              });
            }
            return base(req);
          });
          await c.load();
          await c.loadMore();
          expect(c.items, hasLength(1));
          expect(c.hasMore.value, isTrue);
          expect(c.error.value, isNull);
          failPage2 = false;
          await c.loadMore();
          expect(c.items, hasLength(2));
        },
      );

      test(
        'selama masih ada halaman, angsuran lebih tua dari mutasi terlama disembunyikan',
        () async {
          // Mutasi terlama yang termuat: 20 Nov. Angsuran 18 Nov lebih tua → ditahan.
          final c = build(
            router(
              pages: [
                [trxJson('p1', 'Setor', 1, '2026-11-20 09:00:00')],
                [trxJson('p2', 'Setor', 1, '2026-10-01 09:00:00')],
              ],
              loans: [paidLoan],
              details: {'loan-1': paidLoan},
            ),
          );
          await c.load();
          expect(
            c.items.where((e) => e.kind == TransaksiKind.angsuran),
            isEmpty,
          );
          await c.loadMore(); // semua halaman dimuat → angsuran muncul
          expect(
            c.items.where((e) => e.kind == TransaksiKind.angsuran),
            hasLength(1),
          );
        },
      );

      test('loadMore tidak jalan pada filter Angsuran', () async {
        final requests = <http.Request>[];
        final c = build(
          router(
            pages: [
              [trxJson('p1', 'Setor', 1, '2026-11-20 09:00:00')],
              [trxJson('p2', 'Setor', 1, '2026-10-20 09:00:00')],
            ],
            onRequest: requests.add,
          ),
        );
        await c.load();
        c.setFilter(TransaksiFilter.angsuran);
        await pumpEventQueue();
        requests.clear();
        await c.loadMore();
        expect(requests, isEmpty);
      });
    });

    test('jawaban lama diabaikan saat filter berganti cepat', () async {
      final slow = Completer<void>();
      final c = build((req) async {
        final jenis = req.url.queryParameters['jenis_transaksi'];
        if (req.url.path.endsWith('/simpanan/riwayat')) {
          if (jenis == 'Setor') {
            await slow.future; // jawaban Setor datang terlambat
          }
          return page([
            trxJson(jenis ?? 'x', jenis ?? 'Setor', 1, '2026-11-20 09:00:00'),
          ]);
        }
        return page([]);
      });
      c.setFilter(TransaksiFilter.setoran);
      await pumpEventQueue();
      c.setFilter(TransaksiFilter.penarikan);
      await pumpEventQueue();
      slow.complete();
      await pumpEventQueue();
      expect(c.items.map((e) => e.reference), ['Tarik']);
    });

    test('daftar kosong total → tanpa galat', () async {
      final c = build(router());
      await c.load();
      expect(c.items, isEmpty);
      expect(c.error.value, isNull);
      expect(c.hasMore.value, isFalse);
    });
  });
}
