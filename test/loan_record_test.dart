import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/modules/loan/models/loan_record.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

Map<String, dynamic> installmentJson(
  int n, {
  String status = 'Belum Bayar',
  String due = '2026-12-20',
  String? paidAt,
}) => {
  'uuid': 'a-$n',
  'bulan_ke': n,
  'nominal_pokok': 1000000,
  'nominal_bunga': 50000,
  'total_angsuran': 1050000,
  'tanggal_jatuh_tempo': due,
  'status_pembayaran': status,
  'tanggal_bayar': paidAt,
};

Map<String, dynamic> loanJson({
  String status = 'Disetujui',
  List<Map<String, dynamic>>? angsuran,
}) => {
  'uuid': 'loan-1',
  'kategori_pengajuan': 'Dana Tunai',
  'nominal_pinjaman': 5000000,
  'tenor_bulan': 5,
  'biaya_admin': 50000,
  'dana_diterima': 4950000,
  'angsuran_per_bulan': 1050000,
  'tujuan_pinjaman': 'Biaya pendidikan',
  'status_pengajuan': status,
  'keterangan_approval': null,
  'dokumen_pendukung': [
    {
      'nama_file': 'slip.pdf',
      'url': 'http://x/slip',
      'mimetype': 'application/pdf',
      'size': 1536,
    },
  ],
  'tanggal_pengajuan': '2026-10-20 14:00:00',
  'created_at': '2026-10-20 14:00:00',
  'updated_at': '2026-10-21 09:00:00',
  'produk_pinjaman': {
    'uuid': 'p-1',
    'nama_produk': 'Pinjaman Reguler',
    'tipe_bunga': 'Flat',
    'suku_bunga_tahunan': 12,
    'persen_biaya_admin': 1,
  },
  'angsuran': ?angsuran,
};

void main() {
  group('LoanStatus', () {
    test('memetakan teks server, tanpa peduli huruf besar', () {
      expect(LoanStatus.fromApi('Menunggu Persetujuan'), LoanStatus.menunggu);
      expect(LoanStatus.fromApi('disetujui'), LoanStatus.disetujui);
      expect(LoanStatus.fromApi(' Lunas '), LoanStatus.lunas);
      expect(LoanStatus.fromApi('Ditolak'), LoanStatus.ditolak);
      expect(LoanStatus.fromApi('Diproses'), LoanStatus.diproses);
    });

    test('nilai asing atau null → lainnya', () {
      expect(LoanStatus.fromApi('Dibatalkan'), LoanStatus.lainnya);
      expect(LoanStatus.fromApi(null), LoanStatus.lainnya);
      expect(LoanStatus.fromApi(''), LoanStatus.lainnya);
    });

    test('hanya disetujui, diproses, dan lunas yang punya jadwal', () {
      expect(LoanStatus.disetujui.hasSchedule, isTrue);
      expect(LoanStatus.diproses.hasSchedule, isTrue);
      expect(LoanStatus.lunas.hasSchedule, isTrue);
      expect(LoanStatus.menunggu.hasSchedule, isFalse);
      expect(LoanStatus.ditolak.hasSchedule, isFalse);
      expect(LoanStatus.lainnya.hasSchedule, isFalse);
    });

    test('badgeLabel meringkas hanya Menunggu Persetujuan', () {
      expect(LoanStatus.menunggu.badgeLabel, 'Menunggu');
      expect(LoanStatus.disetujui.badgeLabel, 'Disetujui');
      expect(LoanStatus.lunas.badgeLabel, 'Lunas');
    });

    test('apiValue sama dengan teks yang dikirim ke server', () {
      expect(LoanStatus.menunggu.apiValue, 'Menunggu Persetujuan');
    });
  });

  group('LoanRecord.fromJson', () {
    test('data lengkap terbaca', () {
      final r = LoanRecord.fromJson(loanJson());
      expect(r.uuid, 'loan-1');
      expect(r.nominalPinjaman, 5000000);
      expect(r.tenorBulan, 5);
      expect(r.biayaAdmin, 50000);
      expect(r.danaDiterima, 4950000);
      expect(r.angsuranPerBulan, 1050000);
      expect(r.tujuanPinjaman, 'Biaya pendidikan');
      expect(r.status, LoanStatus.disetujui);
      expect(r.produk?.namaProduk, 'Pinjaman Reguler');
      expect(r.produk?.sukuBungaTahunan, 12);
      expect(r.title, 'Pinjaman Reguler');
      expect(r.submittedAt, DateTime(2026, 10, 20, 14));
      expect(r.keteranganApproval, isNull);
      expect(r.dokumen.single.namaFile, 'slip.pdf');
    });

    test('objek kosong tidak crash dan semua null/kosong', () {
      final r = LoanRecord.fromJson({});
      expect(r.uuid, isNull);
      expect(r.nominalPinjaman, isNull);
      expect(r.status, LoanStatus.lainnya);
      expect(r.title, 'Pinjaman');
      expect(r.produk, isNull);
      expect(r.angsuran, isEmpty);
      expect(r.dokumen, isEmpty);
      expect(r.totalBayar, isNull);
      expect(r.progress, 0);
      expect(r.nextInstallment, isNull);
      expect(r.remaining, 0);
    });

    test(
      'tipe aneh: angka sebagai string, daftar bukan list, elemen bukan map',
      () {
        final r = LoanRecord.fromJson({
          'nominal_pinjaman': '2500000',
          'tenor_bulan': '12',
          'dokumen_pendukung': 'bukan-list',
          'angsuran': [1, 'x', installmentJson(1)],
          'produk_pinjaman': 'bukan-map',
        });
        expect(r.nominalPinjaman, 2500000);
        expect(r.tenorBulan, 12);
        expect(r.dokumen, isEmpty);
        expect(r.angsuran, hasLength(1));
        expect(r.produk, isNull);
      },
    );

    test('angsuran diurutkan menurut bulan_ke', () {
      final r = LoanRecord.fromJson(
        loanJson(
          angsuran: [
            installmentJson(3),
            installmentJson(1),
            installmentJson(2),
          ],
        ),
      );
      expect(r.angsuran.map((a) => a.bulanKe), [1, 2, 3]);
    });

    test('totalBayar = angsuran × tenor', () {
      expect(LoanRecord.fromJson(loanJson()).totalBayar, 5250000);
    });
  });

  group('kemajuan angsuran', () {
    final record = LoanRecord.fromJson(
      loanJson(
        angsuran: [
          installmentJson(
            1,
            status: 'Lunas',
            due: '2026-11-20',
            paidAt: '2026-11-18 10:30:00',
          ),
          installmentJson(2, due: '2026-12-20'),
          installmentJson(3, due: '2027-01-20'),
          installmentJson(4, due: '2027-02-20'),
        ],
      ),
    );

    test('hitung lunas, progres, dan sisa', () {
      expect(record.paidCount, 1);
      expect(record.installmentCount, 4);
      expect(record.progress, 0.25);
      expect(record.remaining, 3150000);
    });

    test('angsuran berikutnya = belum lunas dengan jatuh tempo terdekat', () {
      expect(record.nextInstallment?.bulanKe, 2);
    });

    test('semua lunas → tidak ada angsuran berikutnya, progres penuh', () {
      final done = LoanRecord.fromJson(
        loanJson(
          status: 'Lunas',
          angsuran: [installmentJson(1, status: 'lunas')],
        ),
      );
      expect(done.nextInstallment, isNull);
      expect(done.progress, 1);
      expect(done.remaining, 0);
    });

    test('tanpa jadwal, jumlah angsuran jatuh ke tenor', () {
      expect(LoanRecord.fromJson(loanJson()).installmentCount, 5);
    });
  });

  group('LoanInstallment.isOverdue', () {
    final a = LoanInstallment.fromJson(installmentJson(1, due: '2026-12-20'));

    test('pada hari jatuh tempo belum terlambat', () {
      expect(a.isOverdue(DateTime(2026, 12, 20, 23, 59)), isFalse);
    });

    test('tepat lewat tengah malam setelah jatuh tempo → terlambat', () {
      expect(a.isOverdue(DateTime(2026, 12, 21)), isTrue);
    });

    test('sebelum jatuh tempo tidak terlambat', () {
      expect(a.isOverdue(DateTime(2026, 12, 1)), isFalse);
    });

    test('yang sudah lunas tidak pernah terlambat', () {
      final paid = LoanInstallment.fromJson(
        installmentJson(1, status: 'Lunas', due: '2020-01-01'),
      );
      expect(paid.isOverdue(DateTime(2026, 12, 21)), isFalse);
    });

    test('tanpa tanggal jatuh tempo tidak terlambat', () {
      expect(const LoanInstallment().isOverdue(DateTime(2030)), isFalse);
    });
  });

  group('LoanInstallment.daysUntilDue', () {
    final a = LoanInstallment.fromJson(installmentJson(1, due: '2026-12-20'));

    test('selisih hari kalender, abaikan jam', () {
      expect(a.daysUntilDue(DateTime(2026, 12, 17, 23, 59)), 3);
      expect(a.daysUntilDue(DateTime(2026, 12, 20, 8)), 0);
      expect(a.daysUntilDue(DateTime(2026, 12, 25)), -5);
    });

    test('lintas pergantian bulan dan tahun', () {
      expect(a.daysUntilDue(DateTime(2026, 11, 30)), 20);
      expect(a.daysUntilDue(DateTime(2027, 1, 2)), -13);
    });

    test('tanpa tanggal → null', () {
      expect(const LoanInstallment().daysUntilDue(DateTime(2026)), isNull);
    });
  });

  group('LoanDocument.sizeLabel', () {
    String label(int? size) => LoanDocument(size: size).sizeLabel;

    test('byte, KB, dan MB dengan koma desimal', () {
      expect(label(512), '512 B');
      expect(label(1536), '1,5 KB');
      expect(label(2 * 1024 * 1024), '2,0 MB');
    });

    test('null → -', () => expect(label(null), '-'));
  });

  group('LoanService riwayat', () {
    late SessionStorage storage;
    setUp(() async {
      storage = await newSessionStorage();
      await storage.save(token: 't', refreshToken: 'r');
    });

    test('getRiwayat: path, query, header, dan meta halaman', () async {
      late http.Request seen;
      final api = buildApi(storage, (req) async {
        seen = req;
        return jsonResponse(200, {
          'data': [loanJson()],
          'meta': {'total': 25, 'page': 2, 'limit': 10, 'totalPages': 3},
        });
      });
      final res = await api.loan.getRiwayat(
        page: 2,
        status: 'Menunggu Persetujuan',
      );
      expect(seen.method, 'GET');
      expect(seen.url.path, '/api/v1/pinjaman/riwayat');
      expect(seen.url.queryParameters['page'], '2');
      expect(seen.url.queryParameters['limit'], '10');
      expect(
        seen.url.queryParameters['status_pengajuan'],
        'Menunggu Persetujuan',
      );
      expect(seen.headers['Authorization'], 'Bearer t');
      expect(res.items.single.uuid, 'loan-1');
      expect(res.meta?.hasNext, isTrue);
    });

    test('tanpa status → tidak ada parameter status_pengajuan', () async {
      late http.Request seen;
      final api = buildApi(storage, (req) async {
        seen = req;
        return jsonResponse(200, {'data': [], 'meta': null});
      });
      final res = await api.loan.getRiwayat();
      expect(seen.url.queryParameters.containsKey('status_pengajuan'), isFalse);
      expect(res.items, isEmpty);
      expect(res.meta, isNull);
    });

    test('getRiwayatDetail memakai uuid di path dan memuat angsuran', () async {
      late http.Request seen;
      final api = buildApi(storage, (req) async {
        seen = req;
        return jsonResponse(200, {
          'data': loanJson(angsuran: [installmentJson(1)]),
        });
      });
      final r = await api.loan.getRiwayatDetail('abc-123');
      expect(seen.url.path, '/api/v1/pinjaman/riwayat/abc-123');
      expect(r.angsuran, hasLength(1));
    });

    for (final code in [401, 403, 404, 500]) {
      test('respons $code dilempar sebagai ApiException', () async {
        final api = buildApi(
          storage,
          (_) async => jsonResponse(code, {
            'error': {'code': 'X', 'message': 'gagal $code'},
          }),
        );
        expect(api.loan.getRiwayatDetail('u'), throwsA(isA<ApiException>()));
      });
    }
  });
}
