import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/core/utils/json_utils.dart';
import 'package:koperasi/app/modules/register/models/bank.dart';
import 'package:koperasi/app/modules/register/models/terms_conditions.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

/// Isi asli dari `GET /terms-conditions/active` di backend lokal.
const _realContent = '''### 1. Ketentuan Umum
Dengan mendaftar sebagai anggota Koperasi, Anda menyetujui seluruh ketentuan.

### 2. Hak dan Kewajiban Anggota
1. Setiap anggota berkewajiban membayar Simpanan Pokok.
2. Setiap anggota berkewajiban membayar Simpanan Wajib.

### 3. Kerahasiaan Data
Koperasi berkomitmen menjaga kerahasiaan data pribadi.''';

Map<String, dynamic> _bank(String name, {bool? active = true, String? uuid}) => {
      'uuid': uuid ?? 'id-$name',
      'nama_bank': name,
      'is_active': active,
      'created_at': '2026-10-08 08:59:46',
      'updated_at': '2026-10-08 08:59:46',
    };

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
  });

  group('json_utils', () {
    test('asString: kosong/spasi/Map/List → null; angka → teks', () {
      expect(asString(null), isNull);
      expect(asString('  '), isNull);
      expect(asString({'a': 1}), isNull);
      expect(asString([1]), isNull);
      expect(asString(123), '123');
      expect(asString('  IT '), 'IT');
    });

    test('asBool / asInt / asDateTime menerima variasi tipe', () {
      expect(asBool(true), isTrue);
      expect(asBool(0), isFalse);
      expect(asBool('TRUE'), isTrue);
      expect(asBool('x'), isNull);
      expect(asInt('12'), 12);
      expect(asInt(12.7), 12);
      expect(asInt('abc'), isNull);
      expect(asDateTime('2026-09-27 19:00:52'), DateTime(2026, 9, 27, 19, 0, 52));
      expect(asDateTime('2026-10-08T02:10:24.681Z')?.isUtc, isTrue);
      expect(asDateTime('bukan tanggal'), isNull);
      expect(asDateTime(null), isNull);
    });
  });

  group('model Bank', () {
    test('parse lengkap', () {
      final b = Bank.fromJson(_bank('Bank BJB', uuid: 'u1'));
      expect(b.uuid, 'u1');
      expect(b.namaBank, 'Bank BJB');
      expect(b.isActive, isTrue);
      expect(b.createdAt, DateTime(2026, 10, 8, 8, 59, 46));
      expect(b.isSelectable, isTrue);
    });

    test('JSON kosong / tipe aneh tidak crash', () {
      final b = Bank.fromJson({'uuid': null, 'nama_bank': 123, 'is_active': 'x', 'created_at': {}});
      expect(b.uuid, isNull);
      expect(b.namaBank, '123');
      expect(b.isActive, isNull);
      expect(b.createdAt, isNull);

      final empty = Bank.fromJson({});
      expect(empty.namaBank, isNull);
      expect(empty.displayName, '-');
      expect(empty.isSelectable, isFalse);
    });

    test('is_active=false tidak bisa dipilih', () {
      expect(Bank.fromJson(_bank('X', active: false)).isSelectable, isFalse);
      expect(Bank.fromJson(_bank('X', active: null)).isSelectable, isTrue);
    });
  });

  group('model TermsConditions', () {
    test('konten asli → 3 bagian, nomor judul dibuang, daftar tetap di isi', () {
      final sections = TermsConditions.parseSections(_realContent);
      expect(sections.map((s) => s.title), ['Ketentuan Umum', 'Hak dan Kewajiban Anggota', 'Kerahasiaan Data']);
      expect(sections[0].body, startsWith('Dengan mendaftar'));
      expect(sections[1].body, startsWith('1. Setiap anggota'));
      expect(sections[1].body, contains('2. Setiap anggota'));
    });

    test('tanpa judul markdown → satu bagian berjudul fallback', () {
      final s = TermsConditions.parseSections('Teks biasa\n\n1. Poin satu', fallbackTitle: 'S&K Koperasi');
      expect(s, hasLength(1));
      expect(s.single.title, 'S&K Koperasi');
      expect(s.single.body, 'Teks biasa\n\n1. Poin satu');
    });

    test('teks sebelum judul pertama jadi bagian awal; CRLF didukung', () {
      final s = TermsConditions.parseSections('Pembuka\r\n## A\r\nisi A');
      expect(s.map((e) => e.title), ['Syarat dan Ketentuan', 'A']);
      expect(s.last.body, 'isi A');
    });

    test('kosong / null → tidak ada bagian', () {
      expect(TermsConditions.parseSections(null), isEmpty);
      expect(TermsConditions.parseSections('   \n '), isEmpty);
      expect(const TermsConditions().hasContent, isFalse);
    });

    test('fromJson: field penuh & field hilang', () {
      final t = TermsConditions.fromJson({
        'uuid': 'u', 'title': 'Judul', 'content': _realContent,
        'version': 1.0, 'is_active': true, 'created_at': '2026-11-14 11:34:55',
      });
      expect(t.version, '1.0');
      expect(t.isActive, isTrue);
      expect(t.sections, hasLength(3));

      final e = TermsConditions.fromJson({});
      expect(e.title, isNull);
      expect(e.sections, isEmpty);
    });
  });

  group('MasterService.getBanks', () {
    test('publik (tanpa token), query yang benar; buang bank nonaktif/tanpa nama', () async {
      await storage.save(token: 'tok', refreshToken: 'r'); // ada token pun tidak dikirim
      late Uri url;
      bool hasAuth = true;
      final api = buildApi(storage, (http.Request req) async {
        url = req.url;
        hasAuth = req.headers.containsKey('Authorization');
        return jsonResponse(200, {
          'data': [
            _bank('Bank BCA'),
            _bank('Bank Nonaktif', active: false),
            {'uuid': 'x', 'is_active': true}, // tanpa nama
            _bank('Bank Mandiri'),
          ],
          'meta': null,
        });
      });

      final banks = await api.master.getBanks();
      expect(banks.map((b) => b.namaBank), ['Bank BCA', 'Bank Mandiri']);
      expect(url.path, '/api/v1/master-bank');
      expect(url.queryParameters, {
        'page': '1', 'limit': '25', 'is_active': 'true',
        'sortBy': 'nama_bank', 'sortOrder': 'asc',
      });
      expect(hasAuth, isFalse);
    });

    test('mengambil semua halaman (meta total/totalPages)', () async {
      await storage.save(token: 'tok', refreshToken: 'r');
      final pages = <String>[];
      final api = buildApi(storage, (req) async {
        final page = int.parse(req.url.queryParameters['page']!);
        pages.add('$page');
        return jsonResponse(200, {
          'data': [_bank('Bank P$page')],
          'meta': {'total': 3, 'page': page, 'limit': 25, 'totalPages': 3},
        });
      });

      final banks = await api.master.getBanks();
      expect(pages, ['1', '2', '3']);
      expect(banks.map((b) => b.namaBank), ['Bank P1', 'Bank P2', 'Bank P3']);
    });

    test('server menjawab 401 → ApiException (bukan crash)', () async {
      final api = buildApi(storage, (req) async => jsonResponse(401, {
            'error': {'code': 'UNAUTHORIZED', 'message': 'Token otorisasi tidak ditemukan.'}
          }));
      await expectLater(
        api.master.getBanks(),
        throwsA(isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue)),
      );
    });

    test('data bukan list / item rusak → daftar kosong, tidak crash', () async {
      await storage.save(token: 'tok', refreshToken: 'r');
      final api = buildApi(storage, (_) async => jsonResponse(200, {'data': null}));
      expect(await api.master.getBanks(), isEmpty);
      final api2 = buildApi(storage, (_) async => jsonResponse(200, {'data': ['x', 1, null]}));
      expect(await api2.master.getBanks(), isEmpty);
    });
  });

  group('MasterService.getActiveTerms', () {
    test('sukses: publik (tanpa Authorization) & bagian terurai', () async {
      await storage.save(token: 'tok', refreshToken: 'r'); // ada token pun tidak dikirim
      final api = buildApi(storage, (req) async {
        expect(req.headers.containsKey('Authorization'), isFalse);
        return jsonResponse(200, {
          'data': {
            'uuid': 'u', 'title': 'Syarat dan Ketentuan Keanggotaan Koperasi',
            'content': _realContent, 'version': '1.0', 'is_active': true,
          }
        });
      });

      final terms = await api.master.getActiveTerms();
      expect(terms?.version, '1.0');
      expect(terms?.sections, hasLength(3));
    });

    test('404 (belum ada yang aktif) → null', () async {
      final api = buildApi(storage, (_) async => jsonResponse(404, {
            'error': {'code': 'NOT_FOUND', 'message': 'Syarat dan ketentuan aktif tidak ditemukan.'}
          }));
      expect(await api.master.getActiveTerms(), isNull);
    });

    test('isi kosong → null; error server tetap dilempar', () async {
      final empty = buildApi(storage, (_) async => jsonResponse(200, {'data': {'title': 'X', 'content': ''}}));
      expect(await empty.master.getActiveTerms(), isNull);

      final broken = buildApi(storage, (_) async => jsonResponse(500, {
            'error': {'code': 'INTERNAL_SERVER_ERROR', 'message': 'Server error'}
          }));
      await expectLater(broken.master.getActiveTerms(), throwsA(isA<ApiException>()));
    });
  });
}
