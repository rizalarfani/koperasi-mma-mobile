import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/core/errors/api_exception.dart';
import 'package:koperasi/app/modules/login/dto/login_dto.dart';
import 'package:koperasi/app/services/auth_service.dart';

import 'helpers/test_storage.dart';

http.Response _json(int code, Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), code);

Map<String, dynamic> _loginBody(String role, {String status = 'Aktif'}) => {
      'success': true,
      'data': {
        'user': {
          'uuid': 'u1',
          'nipy': '12345',
          'nama_lengkap': 'Budi',
          'email': 'budi@mail.com',
          'status_keanggotaan': status,
          'role': role,
        },
        'token': 'tok',
        'refreshToken': 'ref',
      },
    };

void main() {
  late SessionStorage session;

  AuthService build(Future<http.Response> Function(http.Request) handler) {
    final client = ApiClient(
      session: session,
      baseUrl: 'http://x/api/v1',
      httpClient: MockClient(handler),
    );
    return AuthService(client: client, session: session);
  }

  setUp(() async {
    session = await newSessionStorage();
  });

  group('login', () {
    test('sukses → sesi tersimpan, body memakai identifier & password', () async {
      Map<String, dynamic>? sent;
      final repo = build((req) async {
        expect(req.url.path, '/api/v1/auth/login');
        expect(req.headers.containsKey('Authorization'), isFalse);
        sent = jsonDecode(req.body);
        return _json(200, _loginBody('Anggota'));
      });

      final user = await repo.login(LoginDto(identifier: 'NIPY1', password: 'pw'));
      expect(sent, {'identifier': 'NIPY1', 'password': 'pw'});
      expect(user.namaLengkap, 'Budi');
      expect(session.token, 'tok');
      expect(session.refreshToken, 'ref');
      expect((session.user)!['role'], 'Anggota');
      expect(session.remember, isTrue);
    });

    test('role Admin ditolak dan sesi TIDAK tersimpan', () async {
      final repo = build((_) async => _json(200, _loginBody('Admin')));
      await expectLater(
        repo.login(LoginDto(identifier: 'a', password: 'b')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'ROLE_NOT_ALLOWED')),
      );
      expect(session.hasSession, isFalse);
    });

    test('kredensial salah → ApiException 401, sesi kosong', () async {
      final repo = build((_) async => _json(401, {
            'error': {'code': 'UNAUTHORIZED', 'message': 'Kredensial tidak valid'}
          }));
      await expectLater(
        repo.login(LoginDto(identifier: 'a', password: 'b')),
        throwsA(isA<ApiException>().having((e) => e.message, 'msg', 'Kredensial tidak valid')),
      );
      expect(session.hasSession, isFalse);
    });

    test('remember=false disimpan sebagai flag', () async {
      final repo = build((_) async => _json(200, _loginBody('Anggota')));
      await repo.login(LoginDto(identifier: 'a', password: 'b', remember: false));
      expect(session.remember, isFalse);
    });
  });

  group('restoreSession', () {
    test('tanpa sesi → null, tanpa request', () async {
      final repo = build((_) async => fail('tidak boleh ada request'));
      expect(await repo.restoreSession(), isNull);
    });

    test('remember=false → sesi dibuang', () async {
      await session.save(token: 't', refreshToken: 'r', remember: false);
      final repo = build((_) async => fail('tidak boleh ada request'));
      expect(await repo.restoreSession(), isNull);
      expect(session.hasSession, isFalse);
    });

    test('token valid → user dari /auth/me', () async {
      await session.save(token: 't', refreshToken: 'r');
      final repo = build((req) async {
        expect(req.url.path, '/api/v1/auth/me');
        expect(req.headers['Authorization'], 'Bearer t');
        return _json(200, {
          'data': (_loginBody('Anggota')['data'] as Map)['user'],
        });
      });
      final user = await repo.restoreSession();
      expect(user?.nipy, '12345');
    });

    test('token & refresh ditolak → null, sesi dihapus, tanpa callback expired', () async {
      await session.save(token: 't', refreshToken: 'r');
      var expiredCalled = false;
      final client = ApiClient(
        session: session,
        baseUrl: 'http://x/api/v1',
        onSessionExpired: () => expiredCalled = true,
        httpClient: MockClient((_) async => _json(401, {
              'error': {'code': 'UNAUTHORIZED', 'message': 'habis'}
            })),
      );
      final repo = AuthService(client: client, session: session);
      expect(await repo.restoreSession(), isNull);
      expect(session.hasSession, isFalse);
      expect(expiredCalled, isFalse);
    });

    test('server tidak terjangkau → pakai user tersimpan', () async {
      await session.save(
        token: 't',
        refreshToken: 'r',
        user: {'uuid': 'u1', 'nipy': '999', 'nama_lengkap': 'Offline', 'role': 'Anggota'},
      );
      final repo = build((_) async => throw const SocketException('down'));
      final user = await repo.restoreSession();
      expect(user?.namaLengkap, 'Offline');
      expect(session.hasSession, isTrue);
    });
  });

  group('logout', () {
    test('sukses → kirim refreshToken & sesi dihapus', () async {
      await session.save(token: 't', refreshToken: 'r1');
      Map<String, dynamic>? sent;
      final repo = build((req) async {
        sent = jsonDecode(req.body);
        return _json(200, {'message': 'Logout berhasil'});
      });
      await repo.logout();
      expect(sent, {'refreshToken': 'r1'});
      expect(session.hasSession, isFalse);
    });

    test('server error / offline → sesi lokal tetap dihapus', () async {
      await session.save(token: 't', refreshToken: 'r1');
      final repo = build((_) async => throw const SocketException('down'));
      await repo.logout();
      expect(session.hasSession, isFalse);
    });

    test('token kedaluwarsa (401) → tidak memicu onSessionExpired', () async {
      await session.save(token: 't', refreshToken: 'r1');
      var expiredCalled = false;
      final client = ApiClient(
        session: session,
        baseUrl: 'http://x/api/v1',
        onSessionExpired: () => expiredCalled = true,
        httpClient: MockClient((_) async => _json(401, {
              'error': {'code': 'UNAUTHORIZED', 'message': 'habis'}
            })),
      );
      await AuthService(client: client, session: session).logout();
      expect(expiredCalled, isFalse);
      expect(session.hasSession, isFalse);
    });
  });
}
