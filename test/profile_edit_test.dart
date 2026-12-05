import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
import 'package:koperasi/app/core/utils/image_utils.dart';
import 'package:koperasi/app/modules/edit_personal/controllers/edit_personal_controller.dart';
import 'package:koperasi/app/modules/edit_personal/views/edit_personal_view.dart';
import 'package:koperasi/app/modules/profile/controllers/profile_controller.dart';
import 'package:koperasi/app/services/session_service.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';
import 'helpers/toast_recorder.dart';

Map<String, dynamic> _profile({
  String? phone = '08123456789',
  String? alamat,
  String? dept = 'IT',
  String? foto,
}) => {
  'success': true,
  'data': {
    ...(profileJson['data'] as Map<String, dynamic>),
    'no_handphone': phone,
    'alamat': alamat,
    'departemen': dept,
    'foto_profil': foto,
  },
};

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
    await storage.save(token: 't', refreshToken: 'r');
  });
  tearDown(() {
    Get.reset();
  });

  group('ImageUtils.validate', () {
    // XFile.fromData tidak menyimpan nama di platform IO → pakai berkas sungguhan.
    XFile file(String name, int size) {
      final dir = Directory.systemTemp.createTempSync('img_');
      final f = File('${dir.path}/$name')..writeAsBytesSync(Uint8List(size));
      return XFile(f.path);
    }

    test('jpg/png ≤ 1 MB lolos', () async {
      final p = await ImageUtils.validate(file('Foto.JPG', 1000));
      expect(p.filename, 'Foto.JPG');
      expect(p.bytes.length, 1000);
      await ImageUtils.validate(file('a.png', ImageUtils.maxBytes));
    });

    test('format salah / terlalu besar ditolak dengan pesan', () async {
      await expectLater(
        ImageUtils.validate(file('a.gif', 10)),
        throwsA(
          isA<ImageValidationException>().having(
            (e) => e.message,
            'm',
            'Format file harus JPG/JPEG/PNG',
          ),
        ),
      );
      await expectLater(
        ImageUtils.validate(file('a.png', ImageUtils.maxBytes + 1)),
        throwsA(
          isA<ImageValidationException>().having(
            (e) => e.message,
            'm',
            'Ukuran file maksimal 1 MB',
          ),
        ),
      );
    });
  });

  group('UserService.updateMe', () {
    test(
      'PATCH multipart: field teks + file dengan content-type & nama; kembalikan profil',
      () async {
        late http.Request seen;
        final api = buildApi(storage, (http.Request req) async {
          seen = req;
          return jsonResponse(
            200,
            _profile(alamat: 'Jl. Baru', foto: 'storage/kyc/foto.jpg'),
          );
        });
        // ignore: avoid_dynamic_calls
        final profile = await api.user.updateMe(
          fields: {'alamat': 'Jl. Baru'},
          files: [_file()],
        );
        final body = utf8.decode(seen.bodyBytes, allowMalformed: true);
        expect(seen.method, 'PATCH');
        expect(seen.url.path, '/api/v1/users/me');
        expect(seen.headers['Authorization'], 'Bearer t');
        expect(seen.headers['content-type'], startsWith('multipart/form-data'));
        expect(body, contains('name="alamat"'));
        expect(body, contains('Jl. Baru'));
        expect(body, contains('name="foto_profil"; filename="saya.png"'));
        expect(body.toLowerCase(), contains('content-type: image/png'));
        expect(profile.alamat, 'Jl. Baru');
        expect(profile.fotoProfil, 'storage/kyc/foto.jpg');
      },
    );
  });

  group('EditPersonalController', () {
    Future<(EditPersonalController, SessionService, List<http.Request>)> setup(
      Future<http.Response> Function(http.Request) patch,
    ) async {
      final calls = <http.Request>[];
      final api = buildApi(
        storage,
        homeRouterForEdit((req) async {
          calls.add(req);
          return patch(req);
        }),
      );
      final session = api.sessionService();
      await session.load();
      return (
        Get.put(EditPersonalController(service: api.user, session: session)),
        session,
        calls,
      );
    }

    test(
      'kolom terisi dari profil; tanpa perubahan tidak ada request',
      () async {
        final (c, _, calls) = await setup(
          (_) async => jsonResponse(200, _profile()),
        );
        expect(c.nameC.text, 'User Baru');
        expect(c.emailC.text, 'zihan@mail.com');
        expect(c.phoneC.text, '08123456789');
        expect(c.addressC.text, '');
        expect(c.changedFields, isEmpty);
        expect(calls, isEmpty);
      },
    );

    test('changedFields hanya yang berubah (spasi dipangkas)', () async {
      final (c, _, _) = await setup((_) async => jsonResponse(200, _profile()));
      c.phoneC.text = ' 0899999 ';
      c.addressC.text = 'Jl. Mawar 1';
      expect(c.changedFields, {
        'no_handphone': '0899999',
        'alamat': 'Jl. Mawar 1',
      });
    });

    testWidgets(
      'galat validasi → fieldErrors terisi per field; hapus saat mengetik',
      (tester) async {
        // save() menampilkan overlay loading → butuh aplikasi GetX.
        await tester.pumpWidget(GetMaterialApp(home: const SizedBox()));
        final api = buildApi(
          storage,
          homeRouterForEdit(
            (_) async => jsonResponse(400, {
              'error': {
                'code': 'VALIDATION_ERROR',
                'message': 'Data yang dikirimkan tidak valid',
                'details': [
                  {'field': 'no_handphone', 'message': 'Nomor tidak valid.'},
                ],
              },
            }),
          ),
        );
        final session = api.sessionService();
        await tester.runAsync(session.load);
        final c = Get.put(
          EditPersonalController(service: api.user, session: session),
        );

        c.phoneC.text = 'abc';
        await c.save();
        await tester.pump(const Duration(seconds: 1));

        expect(c.fieldErrors['no_handphone'], 'Nomor tidak valid.');
        expect(
          session.profile.value?.noHandphone,
          '08123456789',
          reason: 'profil lama tidak berubah',
        );
        c.clearError('no_handphone');
        expect(c.fieldErrors, isEmpty);
      },
    );
  });

  testWidgets(
    'EditPersonalView: pesan galat tampil di bawah kolom, simpan sukses memperbarui profil',
    (tester) async {
      var fail = true;
      final api = buildApi(
        storage,
        homeRouterForEdit(
          (req) async => fail
              ? jsonResponse(400, {
                  'error': {
                    'code': 'VALIDATION_ERROR',
                    'message': 'Data yang dikirimkan tidak valid',
                    'details': [
                      {
                        'field': 'no_handphone',
                        'message': 'Nomor tidak valid.',
                      },
                    ],
                  },
                })
              : jsonResponse(
                  200,
                  _profile(phone: '0811111111', alamat: 'Jl. Baru'),
                ),
        ),
      );
      final session = api.sessionService();
      await tester.runAsync(session.load);
      Get.put(EditPersonalController(service: api.user, session: session));
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GetMaterialApp(home: const EditPersonalView()));
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextField, '08123456789'),
        'abc',
      );
      await tester.tap(find.text('Simpan Data'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Nomor tidak valid.'), findsOneWidget);

      // mengetik lagi menghapus pesan
      await tester.enterText(
        find.widgetWithText(TextField, 'abc'),
        '0811111111',
      );
      await tester.pump();
      expect(find.text('Nomor tidak valid.'), findsNothing);

      fail = false;
      await tester.tap(find.text('Simpan Data'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(session.profile.value?.noHandphone, '0811111111');
      expect(session.profile.value?.alamat, 'Jl. Baru');

    },
  );

  group('ProfileController.changePhoto', () {
    ProfileController build(
      TestApi api,
      Future<PickedImage?> Function() pick,
    ) => ProfileController(
      auth: api.auth,
      user: api.user,
      session: api.sessionService(),
      pickImage: pick,
    );

    final image = PickedImage(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'saya.png',
    );

    testWidgets('unggah foto_profil lalu perbarui profil di sesi', (
      tester,
    ) async {
      http.Request? seen;
      final api = buildApi(
        storage,
        homeRouterForEdit((req) async {
          seen = req;
          return jsonResponse(200, _profile(foto: 'storage/kyc/baru.jpg'));
        }),
      );
      await tester.pumpWidget(GetMaterialApp(home: const SizedBox()));
      final c = build(api, () async => image);

      await c.changePhoto();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(
        utf8.decode(seen!.bodyBytes, allowMalformed: true),
        contains('filename="saya.png"'),
      );
      expect(c.profile.value?.fotoProfil, 'storage/kyc/baru.jpg');
    });

    testWidgets(
      'dibatalkan → tanpa request; gambar ditolak → toast peringatan, tanpa request',
      (tester) async {
        final toasts = ToastRecorder();
        addTearDown(toasts.dispose);
        var calls = 0;
        final api = buildApi(
          storage,
          homeRouterForEdit((_) async {
            calls++;
            return jsonResponse(200, _profile());
          }),
        );
        await tester.pumpWidget(GetMaterialApp(home: const SizedBox()));

        await build(api, () async => null).changePhoto();
        await build(
          api,
          () async =>
              throw const ImageValidationException('Ukuran file maksimal 1 MB'),
        ).changePhoto();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(calls, 0);
        expect(toasts.messages, ['Upload gagal\nUkuran file maksimal 1 MB']);
        expect(toasts.toasts.single.backgroundColor, AppColors.warning.toARGB32());
        await toasts.settle(tester);
      },
    );

    testWidgets('server gagal → profil tidak berubah, toast error', (
      tester,
    ) async {
      final toasts = ToastRecorder();
      addTearDown(toasts.dispose);
      final api = buildApi(
        storage,
        homeRouterForEdit(
          (_) async => jsonResponse(500, {
            'error': {'code': 'X', 'message': 'Gagal unggah'},
          }),
        ),
      );
      await tester.pumpWidget(GetMaterialApp(home: const SizedBox()));
      final c = build(api, () async => image);

      await c.changePhoto();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(c.profile.value, isNull);
      expect(toasts.messages.single, endsWith('Gagal unggah'));
      expect(toasts.toasts.single.backgroundColor, AppColors.error.toARGB32());
      await toasts.settle(tester);
    });
  });
}

ApiFile _file() => ApiFile(
  field: 'foto_profil',
  bytes: Uint8List.fromList([137, 80, 78, 71]),
  filename: 'saya.png',
);

/// Router: GET /users/me → profil awal, PATCH /users/me → [patch].
Handler homeRouterForEdit(Handler patch) => (req) {
  if (req.method == 'PATCH') return patch(req);
  return Future.value(jsonResponse(200, _profile()));
};
