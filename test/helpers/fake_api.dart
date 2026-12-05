import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/services/auth_service.dart';
import 'package:koperasi/app/services/loan_service.dart';
import 'package:koperasi/app/services/master_service.dart';
import 'package:koperasi/app/services/pembiayaan_service.dart';
import 'package:koperasi/app/services/registration_service.dart';
import 'package:koperasi/app/services/session_service.dart';
import 'package:koperasi/app/services/simpanan_service.dart';
import 'package:koperasi/app/services/user_service.dart';

/// Respons contoh persis seperti di Postman collection API KOPERASI.
const profileJson = {
  'success': true,
  'data': {
    'uuid': '86f69443-34bb-47cb-bade-1bba40bb7e6a',
    'nipy': 'NIPY12345',
    'nama_lengkap': 'User Baru',
    'email': 'zihan@mail.com',
    'alamat': null,
    'departemen': 'IT',
    'no_handphone': '08123456789',
    'no_rekening': null,
    'nama_bank': null,
    'status_keanggotaan': 'Aktif',
    'foto_profil': null,
    'foto_ktp': null,
    'foto_selfie': null,
    'role': {
      'uuid': 'a0000000-0000-4000-8000-000000000004',
      'name': 'Anggota',
      'description': 'Anggota Koperasi',
    },
  },
};

const memberCardJson = {
  'success': true,
  'data': {
    'nomor_anggota': 'NIPY12345',
    'nama_lengkap': 'My Honey',
    'departemen': 'IT',
    'tanggal_bergabung': '2026-09-27 19:00:52',
    'status_keanggotaan': 'Aktif',
    'foto_profil': 'storage/kyc/foto_profil-1.jpg',
    'qr_code_data': 'eyJuaXB5IjoiTklQWTEyMzQ1In0=',
    'koperasi_info': {
      'nama': 'Koperasi MMA',
      'legalitas': 'Badan Hukum No. 01/BH/KOP/2026',
    },
  },
};

http.Response jsonResponse(int code, Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), code);

/// Semua service aplikasi, dibangun dari satu `MockClient` dan satu
/// `SessionStorage` (seperti `AppConfig.injectDependency`).
class TestApi {
  TestApi(ApiClient client, this.storage)
      : auth = AuthService(client: client, session: storage),
        registration = RegistrationService(client: client),
        user = UserService(client: client),
        simpanan = SimpananService(client: client),
        master = MasterService(client: client),
        loan = LoanService(client: client),
        pembiayaan = PembiayaanService(client: client);

  final SessionStorage storage;
  final AuthService auth;
  final RegistrationService registration;
  final UserService user;
  final SimpananService simpanan;
  final MasterService master;
  final LoanService loan;
  final PembiayaanService pembiayaan;

  /// `SessionService` seperti di aplikasi (profil lewat `UserService`).
  SessionService sessionService() =>
      SessionService(service: user, storage: storage);
}

TestApi buildApi(
  SessionStorage session,
  Future<http.Response> Function(http.Request) handler,
) {
  final client = ApiClient(
    session: session,
    baseUrl: 'http://x/api/v1',
    httpClient: MockClient(handler),
  );
  return TestApi(client, session);
}

typedef Handler = Future<http.Response> Function(http.Request req);

/// Router untuk layar Home: tiap endpoint punya handler sendiri; yang tidak
/// diberikan menjawab data kosong (profil memakai [profileJson]).
Handler homeRouter({
  Handler? banners,
  Handler? saldo,
  Handler? riwayat,
  Handler? profile,
}) {
  Future<http.Response> empty(http.Request _) async => jsonResponse(200, {
        'data': <Object>[],
        'meta': null,
      });
  return (req) {
    final path = req.url.path;
    if (path.endsWith('/banners')) return (banners ?? empty)(req);
    if (path.endsWith('/simpanan/saldo')) {
      return (saldo ?? (_) async => jsonResponse(200, {'data': [], 'meta': {'total_saldo': 0, 'jumlah_jenis': 0}}))(req);
    }
    if (path.endsWith('/simpanan/riwayat')) return (riwayat ?? empty)(req);
    if (path.endsWith('/users/me')) {
      return (profile ?? (_) async => jsonResponse(200, Map<String, dynamic>.from(profileJson)))(req);
    }
    return Future.value(jsonResponse(404, {
      'error': {'code': 'NOT_FOUND', 'message': 'tidak ada rute tes: $path'}
    }));
  };
}
