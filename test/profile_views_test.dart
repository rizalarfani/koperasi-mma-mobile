import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';
import 'package:koperasi/app/core/components/error_retry_view.dart';
import 'package:koperasi/app/core/components/network_avatar.dart';
import 'package:koperasi/app/modules/profile/controllers/profile_controller.dart';
import 'package:koperasi/app/modules/profile/views/profile_view.dart';
import 'package:koperasi/app/modules/member_card/controllers/member_card_controller.dart';
import 'package:koperasi/app/modules/member_card/views/member_card_view.dart';
import 'package:koperasi/app/modules/personal_detail/controllers/personal_detail_controller.dart';
import 'package:koperasi/app/modules/personal_detail/views/personal_detail_view.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

void main() {
  late SessionStorage storage;

  // Dibuat di setUp (di luar fake-async milik testWidgets) karena GetStorage
  // melakukan I/O file sungguhan; di dalam testWidgets await itu menggantung.
  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });

  tearDown(Get.reset);

  Future<void> pumpView(WidgetTester tester, Widget home) =>
      tester.pumpWidget(GetMaterialApp(home: home));

  testWidgets('Data Pribadi: shimmer → data profil (null tampil "-")', (tester) async {
    final gate = Completer<void>();
    final api = buildApi(storage, (_) async {
      await gate.future;
      return jsonResponse(200, profileJson);
    });
    Get.put(PersonalDetailController(session: api.sessionService()));

    await pumpView(tester, const PersonalDetailView());
    await tester.pump();
    expect(find.byType(ShimmerBox), findsWidgets);
    expect(find.text('User Baru'), findsNothing);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ShimmerBox), findsNothing);
    expect(find.text('User Baru'), findsNWidgets(2)); // nama + atas nama
    expect(find.text('NIPY12345'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('IT'), findsOneWidget);
    // tempat/tgl lahir, jenis kelamin, agama, alamat, kode pos, jabatan,
    // bank, no. rekening
    expect(find.text('-'), findsNWidgets(8));
    expect(find.text('Unit Kerja'), findsNothing);
  });

  testWidgets('Profil: avatar memakai foto_profil_url bertanda tangan', (
    tester,
  ) async {
    const signed = 'http://x/api/v1/files/kyc/a.jpg?expires=9&sig=ab';
    final api = buildApi(
      storage,
      (_) async => jsonResponse(200, {
        'data': {
          'nama_lengkap': 'User Baru',
          'foto_profil': 'storage/kyc/a.jpg',
          'foto_profil_url': signed,
        },
      }),
    );
    final session = api.sessionService();
    Get.put(
      ProfileController(auth: api.auth, user: api.user, session: session),
    );

    await pumpView(tester, const ProfileView());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      tester.widget<NetworkAvatar>(find.byType(NetworkAvatar)).path,
      signed,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Data Pribadi: gagal → pesan + Coba Lagi → berhasil', (tester) async {
    var fail = true;
    final api = buildApi(storage, (_) async => fail
        ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Server sedang bermasalah'}})
        : jsonResponse(200, profileJson));
    Get.put(PersonalDetailController(session: api.sessionService()));

    await pumpView(tester, const PersonalDetailView());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ErrorRetryView), findsOneWidget);
    expect(find.text('Server sedang bermasalah'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('NIPY12345'), findsOneWidget);
  });

  testWidgets('Kartu Anggota: shimmer → kartu dengan QR & tanggal', (tester) async {
    final gate = Completer<void>();
    String? requestedPath;
    final api = buildApi(storage, (http.Request req) async {
      requestedPath = req.url.path; // dicek di akhir, bukan expect di dalam handler
      await gate.future;
      return jsonResponse(200, memberCardJson);
    });
    Get.put(MemberCardController(service: api.user));

    await pumpView(tester, const MemberCardView());
    await tester.pump();
    expect(find.byType(ShimmerBox), findsWidgets);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ShimmerBox), findsNothing);
    expect(find.text('Koperasi MMA'), findsOneWidget);
    expect(find.text('My Honey'), findsOneWidget);
    expect(find.text('NIPY12345'), findsOneWidget);
    expect(find.text('27 Sep 2026'), findsNWidgets(2)); // kartu + baris informasi
    expect(find.text('Aktif'), findsOneWidget); // hanya di baris informasi, bukan di kartu
    expect(find.text('Kartu anggota'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2)); // logo Harkat Negeri + watermark
    expect(find.byType(QrImageView), findsOneWidget);
    expect(requestedPath, '/api/v1/users/kartu-anggota');
  });

  testWidgets('Kartu Anggota: gagal → Coba Lagi', (tester) async {
    var fail = true;
    final api = buildApi(storage, (_) async => fail
        ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Gagal memuat'}})
        : jsonResponse(200, memberCardJson));
    Get.put(MemberCardController(service: api.user));

    await pumpView(tester, const MemberCardView());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Gagal memuat'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Koperasi MMA'), findsOneWidget);
  });
}
