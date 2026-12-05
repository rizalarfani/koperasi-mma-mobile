import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/modules/login/dto/login_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_complete_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_kyc_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_password_dto.dart';
import 'package:koperasi/app/modules/register/dto/register_profile_dto.dart';

const _token = '5c941c6c926c8497f728beedc04af0fd6e4605441d9f505411ab6f92b1d6e7a7';

ApiFile _file(String field, String name) =>
    ApiFile(field: field, bytes: Uint8List.fromList([1, 2, 3]), filename: name);

/// DTO membentuk body request sendiri, jadi nama field API dikunci di sini.
void main() {
  group('LoginDto', () {
    test('toJson hanya memuat identifier dan password', () {
      const dto = LoginDto(identifier: 'NIPY1', password: 'pw');
      expect(dto.toJson(), {'identifier': 'NIPY1', 'password': 'pw'});
    });

    test('remember bawaan true dan tidak ikut dikirim ke server', () {
      const dto = LoginDto(identifier: 'a', password: 'b');
      expect(dto.remember, isTrue);
      expect(const LoginDto(identifier: 'a', password: 'b', remember: false).toJson().containsKey('remember'), isFalse);
    });
  });

  group('RegisterDto (langkah 1)', () {
    test('toJson memakai nama field API', () {
      const dto = RegisterDto(nipy: '10.020.466', namaLengkap: 'Bastian', email: 'b@x.com');
      expect(dto.toJson(), {'nipy': '10.020.466', 'nama_lengkap': 'Bastian', 'email': 'b@x.com'});
    });
  });

  group('RegisterPasswordDto (langkah 3)', () {
    test('pin diisi → ikut dikirim', () {
      const dto = RegisterPasswordDto(registrationToken: _token, password: 'Abcdef12!', pin: '123456');
      expect(dto.toJson(), {'registration_token': _token, 'password': 'Abcdef12!', 'pin': '123456'});
    });

    test('pin null atau kosong → field pin tidak dikirim', () {
      expect(const RegisterPasswordDto(registrationToken: _token, password: 'x').toJson().containsKey('pin'), isFalse);
      expect(
        const RegisterPasswordDto(registrationToken: _token, password: 'x', pin: '').toJson().containsKey('pin'),
        isFalse,
      );
    });
  });

  group('RegisterProfileDto (langkah 4)', () {
    test('toJson memuat semua field profil', () {
      const dto = RegisterProfileDto(
        registrationToken: _token,
        namaLengkap: 'Bastian',
        nik: '3271010101010001',
        jenisKelamin: 'Perempuan',
        departemen: 'Manajemen',
        alamat: 'Jl. Contoh No. 1',
      );
      expect(dto.toJson(), {
        'registration_token': _token,
        'nama_lengkap': 'Bastian',
        'nik': '3271010101010001',
        'jenis_kelamin': 'Perempuan',
        'departemen': 'Manajemen',
        'alamat': 'Jl. Contoh No. 1',
      });
    });
  });

  group('RegisterKycDto (langkah 5)', () {
    final dto = RegisterKycDto(
      registrationToken: _token,
      bankUuid: '33c812bd-3416-468b-9293-e8cedbca5b02',
      noRekening: '1234567809',
      fotoKtp: _file('foto_ktp', 'ktp.jpg'),
      fotoSelfie: _file('foto_selfie', 'selfie.png'),
    );

    test('toFields memuat field teks, tanpa berkas', () {
      expect(dto.toFields(), {
        'registration_token': _token,
        'bank_uuid': '33c812bd-3416-468b-9293-e8cedbca5b02',
        'no_rekening': '1234567809',
      });
    });

    test('files berurutan: KTP lalu selfie', () {
      expect(dto.files.map((f) => f.field), ['foto_ktp', 'foto_selfie']);
      expect(dto.files.map((f) => f.filename), ['ktp.jpg', 'selfie.png']);
    });
  });

  group('RegisterCompleteDto (langkah 6)', () {
    final dto = RegisterCompleteDto(
      registrationToken: _token,
      termsUuid: '3b434aa4-5b40-4f92-8dce-dcb6770248d0',
      tandaTangan: _file('tanda_tangan', 'tanda_tangan.png'),
    );

    test('toFields: agree_terms selalu "true"', () {
      expect(dto.toFields(), {
        'registration_token': _token,
        'agree_terms': 'true',
        'terms_uuid': '3b434aa4-5b40-4f92-8dce-dcb6770248d0',
      });
    });

    test('files hanya berisi tanda tangan', () {
      expect(dto.files.map((f) => f.field), ['tanda_tangan']);
    });
  });
}
