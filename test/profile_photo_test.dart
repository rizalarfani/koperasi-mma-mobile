import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/core/components/network_avatar.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_constants.dart';
import 'package:koperasi/app/modules/member_card/models/member_card.dart';
import 'package:koperasi/app/modules/profile/models/user_profile.dart';
import 'package:koperasi/app/services/session_service.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

const _signed =
    'http://localhost:5000/api/v1/files/kyc/foto_profil-1.jpg?expires=99&sig=ab12';

Map<String, dynamic> _profileWithPhoto(String? url) => {
  'success': true,
  'data': {
    'nama_lengkap': 'User Baru',
    'foto_profil': 'storage/kyc/foto_profil-1.jpg',
    'foto_profil_url': url,
  },
};

void main() {
  group('Model', () {
    test('membaca foto_profil_url dan memakainya sebagai photo', () {
      final profile = UserProfile.fromJson({
        'foto_profil': 'storage/kyc/a.jpg',
        'foto_profil_url': _signed,
      });
      expect(profile.fotoProfilUrl, _signed);
      expect(profile.photo, _signed);

      final card = MemberCard.fromJson({'foto_profil_url': _signed});
      expect(card.fotoProfilUrl, _signed);
    });

    test(
      'tanpa foto_profil_url jatuh ke path lama; keduanya kosong → null',
      () {
        expect(
          UserProfile.fromJson({'foto_profil': 'storage/kyc/a.jpg'}).photo,
          'storage/kyc/a.jpg',
        );
        expect(UserProfile.fromJson({}).photo, isNull);
        expect(UserProfile.fromJson({'foto_profil_url': 12}).photo, '12');
      },
    );
  });

  group('ApiConstants.assetUrl', () {
    const emulator = 'http://10.0.2.2:5000';

    for (final host in ['localhost', '127.0.0.1']) {
      test('URL bertanda tangan ber-host $host diarahkan ke host API', () {
        final url = _signed.replaceFirst('localhost', host);
        expect(
          ApiConstants.assetUrl(url, apiHost: emulator),
          'http://10.0.2.2:5000/api/v1/files/kyc/foto_profil-1.jpg?expires=99&sig=ab12',
        );
      });
    }

    test('port bawaan tidak terbawa bila host API tanpa port', () {
      expect(
        ApiConstants.assetUrl(_signed, apiHost: 'https://api.contoh.test'),
        'https://api.contoh.test/api/v1/files/kyc/foto_profil-1.jpg?expires=99&sig=ab12',
      );
    });

    test('host selain loopback tidak diubah', () {
      const url = 'https://cdn.contoh.test/a.png?x=1';
      expect(ApiConstants.assetUrl(url, apiHost: emulator), url);
    });

    test('path relatif tetap ditempelkan ke host API', () {
      expect(
        ApiConstants.assetUrl('/public/banners/a.png', apiHost: emulator),
        'http://10.0.2.2:5000/public/banners/a.png',
      );
    });
  });

  group('SessionService.refreshExpiredPhoto', () {
    late SessionStorage storage;
    var now = DateTime(2026, 11, 28, 10);
    var calls = 0;

    setUp(() async {
      storage = await newSessionStorage();
      await storage.save(token: 't', refreshToken: 'r');
      now = DateTime(2026, 11, 28, 10);
      calls = 0;
    });

    SessionService build() {
      final api = buildApi(storage, (req) async {
        calls++;
        return jsonResponse(200, _profileWithPhoto('$_signed$calls'));
      });
      return SessionService(
        service: api.user,
        storage: storage,
        now: () => now,
      );
    }

    test(
      'memuat ulang profil sekali, lalu menahan percobaan beruntun',
      () async {
        final session = build();
        await session.load();
        expect(calls, 1);

        await session.refreshExpiredPhoto();
        await session.refreshExpiredPhoto();
        expect(calls, 2);
        expect(session.profile.value?.photo, '${_signed}2');
      },
    );

    test('boleh mencoba lagi setelah jeda lewat', () async {
      final session = build();
      await session.refreshExpiredPhoto();
      now = now.add(SessionService.photoRetryCooldown);
      await session.refreshExpiredPhoto();
      expect(calls, 2);
    });

    test('clear() mengosongkan jeda untuk sesi berikutnya', () async {
      final session = build();
      await session.refreshExpiredPhoto();
      session.clear();
      await session.refreshExpiredPhoto();
      expect(calls, 2);
    });
  });

  testWidgets('gambar gagal dimuat → ikon cadangan dan onLoadError dipanggil', (
    tester,
  ) async {
    var errors = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: NetworkAvatar(path: _signed, onLoadError: () => errors++),
      ),
    );
    // HttpClient di tes selalu menjawab 400.
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(errors, greaterThan(0));
  });

  testWidgets('tanpa foto → ikon cadangan, onLoadError tidak dipanggil', (
    tester,
  ) async {
    var errors = 0;
    await tester.pumpWidget(
      MaterialApp(home: NetworkAvatar(path: null, onLoadError: () => errors++)),
    );
    await tester.pump();

    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(errors, 0);
  });
}
