import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/components/status_badge.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/home/models/saldo_simpanan.dart';
import 'package:koperasi/app/modules/home/models/transaksi_simpanan.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_detail_controller.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_list_controller.dart';
import 'package:koperasi/app/modules/loan/models/loan_record.dart';
import 'package:koperasi/app/modules/loan/views/loan_detail_view.dart';
import 'package:koperasi/app/modules/loan/views/loan_list_view.dart';
import 'package:koperasi/app/modules/simpanan/controllers/simpanan_controller.dart';
import 'package:koperasi/app/modules/simpanan/controllers/simpanan_detail_controller.dart';
import 'package:koperasi/app/modules/simpanan/views/simpanan_detail_view.dart';
import 'package:koperasi/app/modules/simpanan/views/simpanan_view.dart';
import 'package:koperasi/app/modules/transaksi/controllers/transaksi_controller.dart';
import 'package:koperasi/app/modules/transaksi/models/transaksi_item.dart';
import 'package:koperasi/app/modules/transaksi/views/transaksi_detail_view.dart';
import 'package:koperasi/app/modules/transaksi/views/transaksi_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'loan_record_test.dart' show installmentJson, loanJson;
import 'transaksi_test.dart' show page, trxJson;

/// Halaman pengganti untuk rute tujuan navigasi; menampilkan nama rute dan
/// argumen yang diterima.
List<GetPage> _stubPages() => [
  for (final name in [
    AppRoutes.transaksiDetail,
    AppRoutes.loanDetail,
    AppRoutes.simpananDetail,
    AppRoutes.loanSimulation,
    AppRoutes.transaksi,
  ])
    GetPage(
      name: name,
      page: () =>
          Scaffold(body: Text('TUJUAN $name ${Get.arguments.runtimeType}')),
    ),
];

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });
  tearDown(Get.reset);

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(400, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(home: home, getPages: _stubPages()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('StatusBadge', () {
    Future<void> pumpBadge(WidgetTester t, Widget w) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: w)),
      ),
    );

    testWidgets('titik dan teks berwarna sesuai nada, tanpa latar pil', (
      t,
    ) async {
      await pumpBadge(
        t,
        const StatusBadge(label: 'Gagal', tone: BadgeTone.error),
      );
      expect(
        t.widget<Text>(find.text('Gagal')).style?.color,
        BadgeTone.error.foreground,
      );
      expect(find.byType(Icon), findsNothing);
      final dot = t.widget<Container>(find.byType(Container).first);
      expect(
        (dot.decoration as BoxDecoration).color,
        BadgeTone.error.foreground,
      );
    });

    testWidgets('onDark memakai putih agar terbaca di latar marun', (t) async {
      await pumpBadge(
        t,
        const StatusBadge(
          label: 'Disetujui',
          tone: BadgeTone.success,
          onDark: true,
        ),
      );
      expect(t.widget<Text>(find.text('Disetujui')).style?.color, Colors.white);
    });
  });

  group('BadgeTone.fromStatus', () {
    test('memetakan teks status server ke warna', () {
      const expected = {
        'Berhasil': BadgeTone.success,
        'Lunas': BadgeTone.success,
        'Disetujui': BadgeTone.success,
        'Gagal': BadgeTone.error,
        'Ditolak': BadgeTone.error,
        'Dibatalkan': BadgeTone.error,
        'Diproses': BadgeTone.info,
        'Menunggu': BadgeTone.warning,
        'Menunggu Persetujuan': BadgeTone.warning,
        'Belum Bayar': BadgeTone.warning,
        'Belum Lunas': BadgeTone.warning,
        'Entah': BadgeTone.neutral,
      };
      expected.forEach((status, tone) {
        expect(BadgeTone.fromStatus(status), tone, reason: status);
      });
    });

    test('huruf besar/kecil dan spasi diabaikan; null/kosong netral', () {
      expect(BadgeTone.fromStatus('  GAGAL '), BadgeTone.error);
      expect(BadgeTone.fromStatus(null), BadgeTone.neutral);
      expect(BadgeTone.fromStatus(''), BadgeTone.neutral);
    });
  });

  // ------------------------------------------------------------ Transaksi

  group('TransaksiView', () {
    Handler routes({
      List<Map<String, dynamic>>? mutasi,
      List<Map<String, dynamic>>? loans,
      Map<String, Map<String, dynamic>>? details,
      int mutasiStatus = 200,
    }) {
      return (req) async {
        final path = req.url.path;
        if (path.endsWith('/simpanan/riwayat')) {
          if (mutasiStatus != 200) {
            return jsonResponse(mutasiStatus, {
              'error': {'code': 'X', 'message': 'Gagal memuat transaksi'},
            });
          }
          return page(mutasi ?? []);
        }
        if (path.endsWith('/pembiayaan/riwayat')) return page([]);
        if (path.endsWith('/pinjaman/riwayat')) return page(loans ?? []);
        final d = details?[path.split('/').last];
        return d == null
            ? jsonResponse(404, {
                'error': {'code': 'X', 'message': 'x'},
              })
            : jsonResponse(200, {'data': d});
      };
    }

    TransaksiController put(Handler h) {
      final api = buildApi(storage, h);
      return Get.put(
        TransaksiController(
          simpanan: api.simpanan,
          loan: api.loan,
          pembiayaan: api.pembiayaan,
        ),
      );
    }

    final paidLoan = loanJson(
      angsuran: [
        installmentJson(
          1,
          status: 'Lunas',
          paidAt: '2026-10-18 10:30:00',
          due: '2026-10-20',
        ),
      ],
    );

    testWidgets('shimmer saat memuat, lalu daftar dikelompokkan per bulan', (
      tester,
    ) async {
      put(
        routes(
          mutasi: [
            trxJson('a', 'Setor', 100000, '2026-11-20 09:00:00'),
            trxJson('b', 'Tarik', 25000, '2026-10-25 09:00:00'),
          ],
          loans: [paidLoan],
          details: {'loan-1': paidLoan},
        ),
      );
      await tester.pumpWidget(GetMaterialApp(home: const TransaksiView()));
      expect(find.text('Belum ada transaksi'), findsNothing);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Oktober 2026'), findsOneWidget);
      expect(find.text('+ Rp. 100.000'), findsOneWidget);
      expect(find.text('- Rp. 25.000'), findsOneWidget);
      expect(find.text('- Rp. 1.050.000'), findsOneWidget); // angsuran
      expect(find.text('Angsuran Pinjaman'), findsOneWidget);
    });

    testWidgets('chip filter lengkap dan Semua terpilih awal', (tester) async {
      put(routes());
      await pump(tester, const TransaksiView(), size: const Size(1000, 2400));
      for (final l in ['Semua', 'Setoran', 'Penarikan', 'Angsuran']) {
        expect(find.text(l), findsOneWidget);
      }
      expect(
        tester.getSemantics(find.text('Semua')),
        containsSemantics(label: 'Semua', isSelected: true, isButton: true),
      );
    });

    testWidgets('kosong → pesan "Belum ada transaksi"', (tester) async {
      put(routes());
      await pump(tester, const TransaksiView());
      expect(find.text('Belum ada transaksi'), findsOneWidget);
    });

    testWidgets('galat → pesan dan tombol Coba Lagi yang memuat ulang', (
      tester,
    ) async {
      var fail = true;
      final base = routes(
        mutasi: [trxJson('a', 'Setor', 1000, '2026-11-20 09:00:00')],
      );
      put((req) async {
        if (fail && req.url.path.endsWith('/simpanan/riwayat')) {
          return jsonResponse(500, {
            'error': {'code': 'X', 'message': 'Gagal memuat transaksi'},
          });
        }
        return base(req);
      });
      await pump(tester, const TransaksiView());
      expect(find.text('Gagal memuat transaksi'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Coba Lagi');
      expect(find.text('Gagal memuat transaksi'), findsNothing);
      expect(find.text('+ Rp. 1.000'), findsOneWidget);
    });

    testWidgets(
      'angsuran gagal dimuat → pemberitahuan kecil, mutasi tetap tampil',
      (tester) async {
        final base = routes(
          mutasi: [trxJson('a', 'Setor', 1000, '2026-11-20 09:00:00')],
        );
        put((req) async {
          if (req.url.path.endsWith('/pinjaman/riwayat')) {
            return jsonResponse(500, {
              'error': {'code': 'X', 'message': 'Pinjaman gagal'},
            });
          }
          return base(req);
        });
        await pump(tester, const TransaksiView());
        expect(
          find.textContaining('Angsuran belum bisa dimuat'),
          findsOneWidget,
        );
        expect(find.text('+ Rp. 1.000'), findsOneWidget);
        expect(find.text('Coba lagi'), findsOneWidget);
      },
    );

    testWidgets(
      'transaksi gagal diberi lencana status dan nominal tidak berwarna sukses',
      (tester) async {
        put(
          routes(
            mutasi: [
              trxJson(
                'a',
                'Setor',
                5000,
                '2026-11-20 09:00:00',
                status: 'Gagal',
              ),
            ],
          ),
        );
        await pump(tester, const TransaksiView());
        expect(find.text('Gagal'), findsOneWidget); // lencana
        final amount = tester.widget<Text>(find.text('+ Rp. 5.000'));
        expect(amount.style?.color, isNot(const Color(0xFF2E7D32)));
      },
    );

    testWidgets('transaksi berhasil: tanpa lencana', (tester) async {
      put(routes(mutasi: [trxJson('a', 'Setor', 5000, '2026-11-20 09:00:00')]));
      await pump(tester, const TransaksiView());
      expect(find.byType(StatusBadge), findsNothing);
    });

    testWidgets('mengetuk baris membuka detail dengan TransaksiItem', (
      tester,
    ) async {
      put(routes(mutasi: [trxJson('a', 'Setor', 5000, '2026-11-20 09:00:00')]));
      await pump(tester, const TransaksiView());
      await tapText(tester, 'Simpanan Sukarela');
      expect(
        find.text('TUJUAN ${AppRoutes.transaksiDetail} TransaksiItem'),
        findsOneWidget,
      );
    });

    testWidgets('mengetuk chip Setoran menyaring daftar', (tester) async {
      put((req) async {
        if (req.url.path.endsWith('/simpanan/riwayat')) {
          return req.url.queryParameters['jenis_transaksi'] == 'Setor'
              ? page([trxJson('s', 'Setor', 111, '2026-11-20 09:00:00')])
              : page([
                  trxJson('s', 'Setor', 111, '2026-11-20 09:00:00'),
                  trxJson('t', 'Tarik', 222, '2026-11-19 09:00:00'),
                ]);
        }
        return page([]);
      });
      await pump(tester, const TransaksiView());
      expect(find.text('- Rp. 222'), findsOneWidget);
      await tapText(tester, 'Setoran');
      expect(find.text('- Rp. 222'), findsNothing);
      expect(find.text('+ Rp. 111'), findsOneWidget);
    });

    testWidgets('nominal sangat besar tidak overflow di layar sempit', (
      tester,
    ) async {
      put(
        routes(
          mutasi: [trxJson('a', 'Setor', 9999999999999, '2026-11-20 09:00:00')],
        ),
      );
      await pump(tester, const TransaksiView(), size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('9.999.999.999.999'), findsOneWidget);
    });

    testWidgets('halaman berikutnya dimuat lewat tombol "Muat lebih banyak"', (
      tester,
    ) async {
      put((req) async {
        if (req.url.path.endsWith('/simpanan/riwayat')) {
          final p = int.parse(req.url.queryParameters['page'] ?? '1');
          return page(
            [trxJson('p$p', 'Setor', p * 1000, '2026-11-${20 - p} 09:00:00')],
            page: p,
            totalPages: 2,
          );
        }
        return page([]);
      });
      await pump(tester, const TransaksiView());
      expect(find.text('+ Rp. 2.000'), findsNothing);
      await tapText(tester, 'Muat lebih banyak');
      expect(find.text('+ Rp. 2.000'), findsOneWidget);
      expect(find.text('Muat lebih banyak'), findsNothing);
    });
  });

  group('TransaksiDetailView', () {
    // GetMaterialApp tidak bisa memberi arguments pada rute awal; buka lewat Get.to.
    Future<void> open(WidgetTester tester, Object? args) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(home: const SizedBox(), getPages: _stubPages()),
      );
      Get.to(() => const TransaksiDetailView(), arguments: args);
      await tester.pumpAndSettle();
    }

    testWidgets('setoran: semua data mutasi tampil lengkap', (tester) async {
      final item = TransaksiItem.fromSimpanan(
        TransaksiSimpanan.fromJson(
          trxJson('trx-uuid-1', 'Setor', 150000, '2026-11-20 09:05:00'),
        ),
      );
      await open(tester, item);
      expect(find.text('Detail Transaksi'), findsOneWidget);
      expect(find.text('+ Rp. 150.000'), findsOneWidget);
      expect(find.text('20 Nov 2026, 09:05'), findsWidgets);
      expect(find.text('Setoran Simpanan'), findsOneWidget);
      expect(find.text('Sukarela'), findsOneWidget);
      expect(find.text('Simpanan Sukarela'), findsWidgets);
      expect(find.text('Transfer'), findsOneWidget);
      expect(find.text('trx-uuid-1'), findsOneWidget);
      expect(find.text('Berhasil'), findsOneWidget);
      expect(find.text('Lihat Detail Pinjaman'), findsNothing);
    });

    testWidgets('penarikan gagal: tanda minus dan lencana Gagal', (
      tester,
    ) async {
      final item = TransaksiItem.fromSimpanan(
        TransaksiSimpanan.fromJson(
          trxJson('t2', 'Tarik', 5000, '2026-11-20 09:05:00', status: 'Gagal'),
        ),
      );
      await open(tester, item);
      expect(find.text('- Rp. 5.000'), findsOneWidget);
      expect(find.text('Gagal'), findsWidgets);
    });

    testWidgets(
      'angsuran: rincian pokok, bunga, total; tombol ke detail pinjaman',
      (tester) async {
        final loan = LoanRecord.fromJson(loanJson());
        final a = LoanInstallment.fromJson(
          installmentJson(
            2,
            status: 'Lunas',
            due: '2026-12-20',
            paidAt: '2026-12-18 10:00:00',
          ),
        );
        await open(tester, TransaksiItem.fromInstallment(loan, a));
        expect(find.text('Angsuran Pinjaman'), findsOneWidget); // judul hero
        expect(find.text('Pinjaman Reguler'), findsOneWidget); // baris Pinjaman
        expect(find.text('2 dari 5'), findsOneWidget);
        expect(find.text('Rp. 1.000.000'), findsOneWidget);
        expect(find.text('Rp. 50.000'), findsOneWidget);
        expect(find.text('Rp. 1.050.000'), findsOneWidget);
        expect(find.text('20 Des 2026'), findsOneWidget);
        expect(find.text('18 Des 2026, 10:00'), findsWidgets);
        await tapText(tester, 'Lihat Detail Pinjaman');
        expect(
          find.text('TUJUAN ${AppRoutes.loanDetail} LoanRecord'),
          findsOneWidget,
        );
      },
    );

    testWidgets('argumen salah → pesan tidak ditemukan', (tester) async {
      await open(tester, 'bukan-item');
      expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
    });

    testWidgets('data minimal tidak crash dan tampil "-"', (tester) async {
      await open(
        tester,
        const TransaksiItem(
          kind: TransaksiKind.setor,
          title: 'Simpanan',
          subtitle: 'Simpanan',
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('-'), findsWidgets);
    });
  });

  // -------------------------------------------------------------- Simpanan

  group('SimpananView', () {
    Handler saldo(List<Map<String, dynamic>> rows, {num? total}) =>
        (req) async => jsonResponse(200, {
          'data': rows,
          'meta': {
            'total_saldo':
                total ?? rows.fold<num>(0, (a, r) => a + (r['saldo'] as num)),
          },
        });

    testWidgets('total, tiga kartu jenis, dan porsi persen', (tester) async {
      final api = buildApi(
        storage,
        saldo([
          {
            'jenis_simpanan': 'Pokok',
            'saldo': 750000,
            'updated_at': '2026-11-20 09:00:00',
          },
          {'jenis_simpanan': 'Sukarela', 'saldo': 250000},
        ]),
      );
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView());

      expect(find.text('Rp. 1.000.000'), findsOneWidget);
      expect(find.text('Diperbarui 20 Nov 2026'), findsOneWidget);
      expect(find.text('Simpanan Pokok'), findsOneWidget);
      expect(find.text('Simpanan Wajib'), findsOneWidget);
      expect(find.text('Simpanan Sukarela'), findsOneWidget);
      expect(find.text('75% dari total saldo'), findsOneWidget);
      expect(find.text('25% dari total saldo'), findsOneWidget);
      expect(
        find.text('0% dari total saldo'),
        findsOneWidget,
      ); // Wajib belum ada saldo
      expect(find.text('Setoran awal sebagai anggota'), findsOneWidget);
    });

    testWidgets('mengetuk kartu membuka detail dengan baris dan porsinya', (
      tester,
    ) async {
      final api = buildApi(
        storage,
        saldo([
          {'jenis_simpanan': 'Pokok', 'saldo': 100},
        ]),
      );
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView());
      await tapText(tester, 'Simpanan Pokok');
      expect(
        find.text('TUJUAN ${AppRoutes.simpananDetail} _Map<String, Object>'),
        findsOneWidget,
      );
    });

    testWidgets('galat → pesan dan Coba Lagi', (tester) async {
      var fail = true;
      final api = buildApi(storage, (req) async {
        if (fail) {
          return jsonResponse(500, {
            'error': {'code': 'X', 'message': 'Saldo gagal'},
          });
        }
        return jsonResponse(200, {
          'data': [],
          'meta': {'total_saldo': 0},
        });
      });
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView());
      expect(find.text('Saldo gagal'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Coba Lagi');
      expect(find.text('Saldo gagal'), findsNothing);
      expect(find.text('Simpanan Pokok'), findsOneWidget);
    });

    testWidgets('saldo kosong tetap menampilkan tiga jenis dengan Rp. 0', (
      tester,
    ) async {
      final api = buildApi(storage, saldo([], total: 0));
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView());
      expect(find.text('Rp. 0'), findsNWidgets(4));
    });

    testWidgets('layar sempit dan saldo besar tidak overflow', (tester) async {
      final api = buildApi(
        storage,
        saldo([
          {'jenis_simpanan': 'Pokok', 'saldo': 9999999999999},
        ]),
      );
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView(), size: const Size(320, 640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Lihat semua transaksi" pindah ke tab Transaksi', (
      tester,
    ) async {
      final api = buildApi(storage, saldo([], total: 0));
      Get.put(SimpananController(service: api.simpanan));
      await pump(tester, const SimpananView());
      await tapText(tester, 'Lihat semua transaksi');
      expect(
        find.textContaining('TUJUAN ${AppRoutes.transaksi}'),
        findsOneWidget,
      );
    });
  });

  group('SimpananDetailView', () {
    Future<void> openDetail(
      WidgetTester tester,
      Handler h,
      SaldoRow row,
      double share,
    ) async {
      final api = buildApi(storage, h);
      Get.put(
        SimpananDetailController(service: api.simpanan, row: row, share: share),
      );
      await pump(tester, const SimpananDetailView());
    }

    testWidgets('informasi lengkap Pokok dan mutasi terbarunya', (
      tester,
    ) async {
      await openDetail(
        tester,
        (req) async => page([
          trxJson(
            'a',
            'Setor',
            1000000,
            '2026-10-20 09:00:00',
            kategori: 'Pokok',
          ),
        ]),
        SaldoRow(
          'Pokok',
          1000000,
          createdAt: DateTime(2026, 1, 5),
          updatedAt: DateTime(2026, 10, 20, 9),
        ),
        0.5,
      );
      expect(find.text('Simpanan Pokok'), findsWidgets);
      expect(find.text('Rp. 1.000.000'), findsWidgets);
      expect(find.text('Setoran awal sebagai anggota'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Tidak, selama masih anggota aktif'), findsOneWidget);
      expect(find.text('5 Jan 2026'), findsOneWidget);
      expect(find.text('20 Okt 2026, 09:00'), findsOneWidget);
      expect(find.text('+ Rp. 1.000.000'), findsOneWidget); // mutasi
    });

    testWidgets('Sukarela dapat ditarik', (tester) async {
      await openDetail(
        tester,
        (req) async => page([]),
        const SaldoRow('Sukarela', 0),
        0,
      );
      expect(find.text('Ya'), findsOneWidget);
      expect(find.text('Belum ada mutasi untuk simpanan ini.'), findsOneWidget);
      expect(
        find.text('-'),
        findsNWidgets(2),
      ); // tanpa tanggal tercatat/diperbarui
    });

    testWidgets('galat mutasi → Coba Lagi, informasi saldo tetap tampil', (
      tester,
    ) async {
      await openDetail(
        tester,
        (req) async => jsonResponse(500, {
          'error': {'code': 'X', 'message': 'Mutasi gagal'},
        }),
        const SaldoRow('Wajib', 5000),
        1,
      );
      expect(find.text('Mutasi gagal'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------- Pinjam

  group('LoanListController', () {
    LoanListController make(Handler h) =>
        LoanListController(service: buildApi(storage, h).loan);

    Map<String, dynamic> loan(String id, {String status = 'Disetujui'}) => {
      ...loanJson(status: status),
      'uuid': id,
    };

    test('memuat halaman pertama dan meta', () async {
      final c = make(
        (_) async => jsonResponse(200, {
          'data': [loan('a')],
          'meta': {'total': 12, 'page': 1, 'limit': 10, 'totalPages': 2},
        }),
      );
      await c.load();
      expect(c.items.single.uuid, 'a');
      expect(c.hasMore.value, isTrue);
      expect(c.isLoading.value, isFalse);
    });

    test('loadMore menambah halaman 2 lalu berhenti', () async {
      final pages = <String>[];
      final c = make((req) async {
        final p = req.url.queryParameters['page']!;
        pages.add(p);
        return jsonResponse(200, {
          'data': [loan('p$p')],
          'meta': {
            'total': 2,
            'page': int.parse(p),
            'limit': 10,
            'totalPages': 2,
          },
        });
      });
      await c.load();
      await c.loadMore();
      await c.loadMore();
      expect(c.items.map((e) => e.uuid), ['p1', 'p2']);
      expect(pages, ['1', '2']);
    });

    test('setStatus mengirim status_pengajuan dan mengganti daftar', () async {
      final seen = <String?>[];
      final c = make((req) async {
        seen.add(req.url.queryParameters['status_pengajuan']);
        return jsonResponse(200, {
          'data': [loan('x')],
          'meta': null,
        });
      });
      await c.load();
      c.setStatus(LoanStatus.ditolak);
      await pumpEventQueue();
      expect(seen, [null, 'Ditolak']);
      c.setStatus(LoanStatus.ditolak); // sama → tidak memuat ulang
      await pumpEventQueue();
      expect(seen, hasLength(2));
      c.setStatus(null);
      await pumpEventQueue();
      expect(seen.last, isNull);
    });

    test('galat memuat → pesan, daftar kosong', () async {
      final c = make(
        (_) async => jsonResponse(500, {
          'error': {'code': 'X', 'message': 'Pinjaman gagal'},
        }),
      );
      await c.load();
      expect(c.error.value, 'Pinjaman gagal');
      expect(c.items, isEmpty);
      expect(c.isLoading.value, isFalse);
    });

    test('loadMore gagal: daftar tetap dan bisa dicoba lagi', () async {
      var fail = true;
      final c = make((req) async {
        final p = req.url.queryParameters['page']!;
        if (p == '2' && fail) {
          return jsonResponse(500, {
            'error': {'code': 'X', 'message': 'x'},
          });
        }
        return jsonResponse(200, {
          'data': [loan('p$p')],
          'meta': {
            'total': 2,
            'page': int.parse(p),
            'limit': 10,
            'totalPages': 2,
          },
        });
      });
      await c.load();
      await c.loadMore();
      expect(c.items, hasLength(1));
      expect(c.hasMore.value, isTrue);
      fail = false;
      await c.loadMore();
      expect(c.items, hasLength(2));
    });
  });

  group('LoanListView', () {
    Map<String, dynamic> loan(
      String id,
      String status, {
      num nominal = 5000000,
    }) => {
      ...loanJson(status: status),
      'uuid': id,
      'nominal_pinjaman': nominal,
    };

    LoanListController put(Handler h) =>
        Get.put(LoanListController(service: buildApi(storage, h).loan));

    testWidgets('kartu menampilkan produk, nominal, status, tenor, angsuran', (
      tester,
    ) async {
      put(
        (_) async => jsonResponse(200, {
          'data': [loan('a', 'Menunggu Persetujuan')],
          'meta': null,
        }),
      );
      await pump(tester, const LoanListView());
      expect(find.text('Pinjaman Reguler'), findsOneWidget);
      expect(find.text('Rp. 5.000.000'), findsOneWidget);
      expect(find.text('Menunggu Persetujuan'), findsOneWidget); // chip filter
      expect(find.text('Menunggu'), findsOneWidget); // lencana ringkas
      expect(find.text('5 bulan'), findsOneWidget);
      expect(find.text('Rp. 1.050.000'), findsOneWidget);
      expect(find.text('Diajukan 20 Okt 2026'), findsOneWidget);
    });

    testWidgets('warna lencana per status', (tester) async {
      expect(loanTone(LoanStatus.menunggu), BadgeTone.warning);
      expect(loanTone(LoanStatus.diproses), BadgeTone.info);
      expect(loanTone(LoanStatus.disetujui), BadgeTone.success);
      expect(loanTone(LoanStatus.lunas), BadgeTone.success);
      expect(loanTone(LoanStatus.ditolak), BadgeTone.error);
      expect(loanTone(LoanStatus.lainnya), BadgeTone.neutral);
    });

    testWidgets('mengetuk kartu membuka detail dengan LoanRecord', (
      tester,
    ) async {
      put(
        (_) async => jsonResponse(200, {
          'data': [loan('a', 'Disetujui')],
          'meta': null,
        }),
      );
      await pump(tester, const LoanListView());
      await tapText(tester, 'Rp. 5.000.000');
      expect(
        find.text('TUJUAN ${AppRoutes.loanDetail} LoanRecord'),
        findsOneWidget,
      );
    });

    testWidgets('ajakan simulasi membuka halaman simulasi', (tester) async {
      put((_) async => jsonResponse(200, {'data': [], 'meta': null}));
      await pump(tester, const LoanListView());
      await tapText(tester, 'Butuh dana?');
      expect(
        find.textContaining('TUJUAN ${AppRoutes.loanSimulation}'),
        findsOneWidget,
      );
    });

    testWidgets('kosong tanpa filter vs kosong dengan filter', (tester) async {
      put((_) async => jsonResponse(200, {'data': [], 'meta': null}));
      await pump(tester, const LoanListView(), size: const Size(1000, 2400));
      expect(find.text('Belum ada pengajuan pinjaman'), findsOneWidget);
      await tapText(tester, 'Ditolak');
      expect(find.text('Tidak ada pinjaman dengan status ini'), findsOneWidget);
      expect(find.text('Belum ada pengajuan pinjaman'), findsNothing);
    });

    testWidgets('galat → Coba Lagi memuat ulang', (tester) async {
      var fail = true;
      put(
        (_) async => fail
            ? jsonResponse(500, {
                'error': {'code': 'X', 'message': 'Pinjaman gagal'},
              })
            : jsonResponse(200, {
                'data': [loan('a', 'Disetujui')],
                'meta': null,
              }),
      );
      await pump(tester, const LoanListView());
      expect(find.text('Pinjaman gagal'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Coba Lagi');
      expect(find.text('Rp. 5.000.000'), findsOneWidget);
    });

    testWidgets('layar sempit dan nominal besar tidak overflow', (
      tester,
    ) async {
      put(
        (_) async => jsonResponse(200, {
          'data': [loan('a', 'Menunggu Persetujuan', nominal: 9999999999999)],
          'meta': null,
        }),
      );
      await pump(tester, const LoanListView(), size: const Size(320, 640));
      expect(tester.takeException(), isNull);
    });
  });

  group('LoanDetailController', () {
    test('menampilkan data daftar dulu, lalu diganti detail lengkap', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(200, {
          'data': loanJson(angsuran: [installmentJson(1)]),
        }),
      );
      final c = LoanDetailController(
        service: api.loan,
        initial: LoanRecord.fromJson(loanJson()),
      );
      expect(c.record.value.angsuran, isEmpty);
      await c.load();
      expect(c.record.value.angsuran, hasLength(1));
      expect(c.isLoading.value, isFalse);
    });

    test('galat → data daftar tetap, pesan galat terisi', () async {
      final api = buildApi(
        storage,
        (_) async => jsonResponse(404, {
          'error': {'code': 'X', 'message': 'Tidak ditemukan'},
        }),
      );
      final c = LoanDetailController(
        service: api.loan,
        initial: LoanRecord.fromJson(loanJson()),
      );
      await c.load();
      expect(c.error.value, 'Tidak ditemukan');
      expect(c.record.value.uuid, 'loan-1');
    });

    test('tanpa uuid → tidak ada request', () async {
      var calls = 0;
      final api = buildApi(storage, (_) async {
        calls++;
        return jsonResponse(200, {'data': {}});
      });
      final c = LoanDetailController(
        service: api.loan,
        initial: const LoanRecord(),
      );
      await c.load();
      expect(calls, 0);
      expect(c.isLoading.value, isFalse);
    });
  });

  group('LoanDetailView', () {
    Future<LoanDetailController> openLoan(
      WidgetTester tester,
      Map<String, dynamic> listJson,
      Handler h, {
      Size size = const Size(400, 4000),
    }) async {
      final api = buildApi(storage, h);
      final c = Get.put(
        LoanDetailController(
          service: api.loan,
          initial: LoanRecord.fromJson(listJson),
        ),
      );
      await pump(tester, const LoanDetailView(), size: size);
      return c;
    }

    final detail = loanJson(
      angsuran: [
        installmentJson(
          1,
          status: 'Lunas',
          due: '2026-11-20',
          paidAt: '2026-11-18 10:30:00',
        ),
        installmentJson(2, due: '2020-01-01'), // lewat jatuh tempo
        installmentJson(3, due: '2099-01-20'),
      ],
    )..['keterangan_approval'] = 'Disetujui oleh bendahara';

    testWidgets('menampilkan seluruh data pinjaman', (tester) async {
      await openLoan(
        tester,
        loanJson(),
        (_) async => jsonResponse(200, {'data': detail}),
      );

      // Hero
      expect(find.text('Rp. 5.000.000'), findsWidgets);
      expect(find.text('1 dari 3 angsuran lunas'), findsOneWidget);
      expect(find.text('Angsuran berikutnya'), findsOneWidget);
      // Rincian dana & pembayaran
      expect(find.text('- Rp. 50.000'), findsOneWidget);
      expect(find.text('Rp. 4.950.000'), findsOneWidget);
      expect(find.text('Rp. 5.250.000'), findsOneWidget); // total bayar
      expect(find.text('5 bulan'), findsOneWidget);
      // Produk
      expect(find.text('Flat'), findsOneWidget);
      expect(find.text('12% / tahun'), findsOneWidget);
      expect(find.text('1%'), findsOneWidget);
      // Pengajuan
      expect(find.text('Biaya pendidikan'), findsOneWidget);
      expect(find.text('Dana Tunai'), findsOneWidget);
      expect(
        find.text('Catatan koperasi: Disetujui oleh bendahara'),
        findsOneWidget,
      );
      expect(find.text('loan-1'), findsOneWidget);
      // Dokumen
      expect(find.text('slip.pdf'), findsOneWidget);
      expect(find.text('1,5 KB'), findsOneWidget);
      // Jadwal
      expect(find.text('Angsuran ke-1'), findsOneWidget);
      expect(find.text('Dibayar 18 Nov 2026'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('Terlambat'), findsOneWidget); // jadwal
      expect(
        find.textContaining(RegExp(r'^Terlambat \d+ hari$')),
        findsOneWidget,
      ); // hero
      expect(find.text('Belum bayar'), findsOneWidget);
      expect(
        find.textContaining('Pokok Rp. 1.000.000 · Bunga Rp. 50.000'),
        findsNWidgets(3),
      );
    });

    testWidgets(
      'tanpa catatan koperasi dan tanpa dokumen: bagian itu tidak ada',
      (tester) async {
        final bare = {...loanJson(), 'dokumen_pendukung': []};
        await openLoan(
          tester,
          bare,
          (_) async => jsonResponse(200, {'data': bare}),
        );
        expect(find.textContaining('Catatan koperasi'), findsNothing);
        expect(find.text('Dokumen Pendukung'), findsNothing);
      },
    );

    testWidgets('pinjaman belum disetujui: penjelasan jadwal', (tester) async {
      final waiting = loanJson(status: 'Menunggu Persetujuan');
      await openLoan(
        tester,
        waiting,
        (_) async => jsonResponse(200, {'data': waiting}),
      );
      expect(
        find.text('Jadwal angsuran tersedia setelah pinjaman disetujui.'),
        findsOneWidget,
      );
      expect(find.text('Angsuran berikutnya'), findsNothing);
    });

    testWidgets('disetujui tetapi jadwal kosong: pesan belum tersedia', (
      tester,
    ) async {
      final approved = loanJson();
      await openLoan(
        tester,
        approved,
        (_) async => jsonResponse(200, {'data': approved}),
      );
      expect(find.text('Jadwal angsuran belum tersedia.'), findsOneWidget);
    });

    testWidgets('galat jadwal → Coba Lagi, rincian dari daftar tetap tampil', (
      tester,
    ) async {
      var fail = true;
      await openLoan(
        tester,
        loanJson(),
        (_) async => fail
            ? jsonResponse(500, {
                'error': {'code': 'X', 'message': 'Jadwal gagal'},
              })
            : jsonResponse(200, {'data': detail}),
      );
      expect(find.text('Jadwal gagal'), findsOneWidget);
      expect(find.text('Rp. 4.950.000'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Coba Lagi');
      expect(find.text('Angsuran ke-1'), findsOneWidget);
    });

    testWidgets('data kosong total tidak crash', (tester) async {
      await openLoan(tester, {}, (_) async => jsonResponse(200, {'data': {}}));
      expect(tester.takeException(), isNull);
    });

    testWidgets('layar sempit tidak overflow dengan jadwal penuh', (
      tester,
    ) async {
      await openLoan(
        tester,
        loanJson(),
        (_) async => jsonResponse(200, {'data': detail}),
        size: const Size(320, 4000),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
