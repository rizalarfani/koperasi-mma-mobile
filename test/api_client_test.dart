import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';

import 'helpers/test_storage.dart';

http.Response _json(int code, Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      code,
      headers: {'content-type': 'application/json'},
    );

void main() {
  late SessionStorage session;

  setUp(() async {
    session = await newSessionStorage();
  });

  test('menambahkan Bearer token dan mem-parse envelope sukses', () async {
    await session.save(token: 't1', refreshToken: 'r1');
    String? auth;
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      httpClient: MockClient((req) async {
        auth = req.headers['Authorization'];
        return _json(200, {
          'success': true,
          'message': 'ok',
          'data': [
            {'a': 1}
          ],
          'meta': {'page': 1, 'limit': 10, 'total_data': 3, 'total_page': 1},
        });
      }),
    );

    final res = await client.get('/master-bank', query: {'limit': 10});
    expect(auth, 'Bearer t1');
    expect(res.dataList.single['a'], 1);
    expect(res.page!.total, 3);
  });

  test('401 → refresh token → request diulang sekali (multipart)', () async {
    await session.save(token: 'old', refreshToken: 'r1');
    final seen = <String>[];
    var refreshCalls = 0;
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      httpClient: MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh-token')) {
          refreshCalls++;
          return _json(200, {
            'data': {'token': 'new'}
          });
        }
        seen.add(req.headers['Authorization']!);
        return req.headers['Authorization'] == 'Bearer old'
            ? _json(401, {
                'error': {'code': 'UNAUTHORIZED', 'message': 'expired'}
              })
            : _json(200, {'message': 'Profil berhasil diperbarui.'});
      }),
    );

    final res = await client.patchMultipart('/users/me', fields: {'alamat': 'x'});
    expect(res.message, 'Profil berhasil diperbarui.');
    expect(seen, ['Bearer old', 'Bearer new']);
    expect(refreshCalls, 1);
    expect(session.token, 'new');
  });

  test('refresh ditolak → sesi dihapus & onSessionExpired dipanggil', () async {
    await session.save(token: 'old', refreshToken: 'r1');
    var expired = false;
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      onSessionExpired: () => expired = true,
      httpClient: MockClient((req) async => _json(401, {
            'error': {'code': 'UNAUTHORIZED', 'message': 'habis'}
          })),
    );

    await expectLater(
      client.get('/users/me'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(expired, isTrue);
    expect(session.hasSession, isFalse);
  });

  for (final message in ['PIN yang dimasukkan salah.', 'PIN lama salah.']) {
    test('401 "$message" → tidak refresh, tidak mengulang, sesi utuh', () async {
      await session.save(token: 'old', refreshToken: 'r1');
      final paths = <String>[];
      var expired = false;
      final client = ApiClient(
        session: session,
        baseUrl: 'http://x/api/v1',
        onSessionExpired: () => expired = true,
        httpClient: MockClient((req) async {
          paths.add(req.url.path);
          return _json(401, {
            'error': {'code': 'UNAUTHORIZED', 'message': message}
          });
        }),
      );

      await expectLater(
        client.postMultipart('/pinjaman/pengajuan', fields: {'pin': '000000'}),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'status', 401)
            .having((e) => e.message, 'pesan', message)),
      );
      expect(paths, ['/api/v1/pinjaman/pengajuan']);
      expect(session.token, 'old');
      expect(expired, isFalse);
    });
  }

  test('401 soal akun (bukan PIN) tetap me-refresh token', () async {
    await session.save(token: 'old', refreshToken: 'r1');
    var refreshCalls = 0;
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      httpClient: MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh-token')) {
          refreshCalls++;
          return _json(200, {
            'data': {'token': 'new'}
          });
        }
        return req.headers['Authorization'] == 'Bearer old'
            ? _json(401, {
                'error': {
                  'code': 'UNAUTHORIZED',
                  'message': 'Pengguna tidak ditemukan atau telah dihapus.',
                }
              })
            : _json(200, {'message': 'ok'});
      }),
    );

    await client.get('/users/me');
    expect(refreshCalls, 1);
  });

  test('error validasi dipetakan per field', () async {
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      httpClient: MockClient((req) async => _json(400, {
            'error': {
              'code': 'VALIDATION_ERROR',
              'message': 'Data yang dikirimkan tidak valid',
              'details': [
                {'field': 'nama_lengkap', 'message': 'Terlalu pendek'}
              ],
            }
          })),
    );

    await expectLater(
      client.post('/auth/login', body: {'identifier': 'a'}, auth: false),
      throwsA(isA<ApiException>()
          .having((e) => e.isValidation, 'validation', isTrue)
          .having((e) => e.fieldErrors['nama_lengkap'], 'field', 'Terlalu pendek')),
    );
  });
}
