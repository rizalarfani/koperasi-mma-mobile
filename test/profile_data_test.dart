import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/utils/app_utils.dart';
import 'package:koperasi/app/modules/member_card/models/member_card.dart';
import 'package:koperasi/app/modules/profile/models/user_profile.dart';
import 'package:koperasi/app/services/session_service.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });

  group('model', () {
    test('UserProfile: role objek, field null/kosong → null', () {
      final p = UserProfile.fromJson({
        ...(profileJson['data'] as Map<String, dynamic>),
        'alamat': '   ',
      });
      expect(p.namaLengkap, 'User Baru');
      expect(p.roleName, 'Anggota');
      expect(p.alamat, isNull);
      expect(p.noRekening, isNull);
      expect(p.departemen, 'IT');
      expect(p.isVerified, isTrue);
    });

    test('UserProfile: status selain Aktif → belum terverifikasi', () {
      final p = UserProfile.fromJson({
        ...(profileJson['data'] as Map<String, dynamic>),
        'status_keanggotaan': 'Menunggu Verifikasi',
      });
      expect(p.isVerified, isFalse);
    });

    test('MemberCard: parse tanggal "yyyy-MM-dd HH:mm:ss" & info koperasi', () {
      final c = MemberCard.fromJson(memberCardJson['data'] as Map<String, dynamic>);
      expect(c.koperasiNama, 'Koperasi MMA');
      expect(c.tanggalBergabung, DateTime(2026, 9, 27, 19, 0, 52));
      expect(c.isActive, isTrue);
      expect(AppUtils.formatDate(c.tanggalBergabung), '27 Sep 2026');
    });

    test('formatDate & orDash', () {
      expect(AppUtils.formatDate(null), '-');
      expect(AppUtils.formatDate(DateTime(2026, 10, 5)), '5 Okt 2026');
      expect(AppUtils.orDash(null), '-');
      expect(AppUtils.orDash('  '), '-');
      expect(AppUtils.orDash('IT'), 'IT');
    });
  });

  group('SessionService', () {
    test('load → profil terisi; load tanpa force tidak request ulang', () async {
      var calls = 0;
      final svc = SessionService(
        service: buildApi(storage, (req) async {
          calls++;
          expect(req.url.path, '/api/v1/users/me');
          expect(req.headers['Authorization'], 'Bearer t');
          return jsonResponse(200, profileJson);
        }).user,
        storage: storage,
      );

      await svc.load();
      expect(svc.profile.value?.namaLengkap, 'User Baru');
      expect(svc.isLoading.value, isFalse);

      await svc.load();
      expect(calls, 1);
      await svc.load(force: true);
      expect(calls, 2);
    });

    test('panggilan bersamaan berbagi satu request', () async {
      var calls = 0;
      final gate = Completer<void>();
      final svc = SessionService(
        service: buildApi(storage, (req) async {
          calls++;
          await gate.future;
          return jsonResponse(200, profileJson);
        }).user,
        storage: storage,
      );

      final a = svc.load(force: true);
      final b = svc.load(force: true);
      gate.complete();
      await Future.wait([a, b]);
      expect(calls, 1);
    });

    test('error server → error terisi, profil tetap null; retry berhasil', () async {
      var fail = true;
      final svc = SessionService(
        service: buildApi(storage, (req) async => fail
            ? jsonResponse(500, {
                'error': {'code': 'INTERNAL_SERVER_ERROR', 'message': 'Server error'}
              })
            : jsonResponse(200, profileJson)).user,
        storage: storage,
      );

      await svc.load();
      expect(svc.profile.value, isNull);
      expect(svc.error.value, 'Server error');
      expect(svc.isLoading.value, isFalse);

      fail = false;
      await svc.load(force: true);
      expect(svc.error.value, isNull);
      expect(svc.profile.value, isNotNull);
    });

    test('error saat refresh → data lama tetap ada', () async {
      var fail = false;
      final svc = SessionService(
        service: buildApi(storage, (req) async => fail
            ? jsonResponse(500, {'error': {'code': 'X', 'message': 'gagal'}})
            : jsonResponse(200, profileJson)).user,
        storage: storage,
      );
      await svc.load();
      fail = true;
      await svc.load(force: true);
      expect(svc.profile.value?.namaLengkap, 'User Baru');
      expect(svc.error.value, 'gagal');
    });

    test('clear() saat request berjalan → hasil lama diabaikan', () async {
      final gate = Completer<void>();
      final svc = SessionService(
        service: buildApi(storage, (req) async {
          await gate.future;
          return jsonResponse(200, profileJson);
        }).user,
        storage: storage,
      );

      final pending = svc.load(force: true);
      svc.clear(); // mis. logout / ganti akun
      gate.complete();
      await pending;
      expect(svc.profile.value, isNull);
      expect(svc.isLoading.value, isFalse);
    });
  });
}
