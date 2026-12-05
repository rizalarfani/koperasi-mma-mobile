import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:koperasi/app/config/app_config.dart';
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/core/constants/global_constants.dart';
import 'package:koperasi/app/services/auth_service.dart';
import 'package:koperasi/app/services/loan_service.dart';
import 'package:koperasi/app/services/master_service.dart';
import 'package:koperasi/app/services/pembiayaan_service.dart';
import 'package:koperasi/app/services/registration_service.dart';
import 'package:koperasi/app/services/session_service.dart';
import 'package:koperasi/app/services/simpanan_service.dart';
import 'package:koperasi/app/services/user_service.dart';

import 'helpers/test_storage.dart';

/// Binding GetX memanggil `getIt.get<T>()` saat halaman dibuka, jadi tipe yang
/// lupa didaftarkan di `AppConfig` baru ketahuan saat runtime. Tes ini
/// menangkapnya lebih awal.
void main() {
  setUp(() async {
    await newSessionStorage(); // memasang mock path_provider untuk GetStorage
    await GetStorage.init();
    await getIt.reset();
    AppConfig.injectDependency();
  });
  tearDown(() async => getIt.reset());

  // Satu-satunya tempat daftar tipe terdaftar; ikut diperbarui bersama AppConfig.
  Map<String, bool> registered() => {
        'SessionStorage': getIt.isRegistered<SessionStorage>(),
        'ApiClient': getIt.isRegistered<ApiClient>(),
        'AuthService': getIt.isRegistered<AuthService>(),
        'RegistrationService': getIt.isRegistered<RegistrationService>(),
        'UserService': getIt.isRegistered<UserService>(),
        'SimpananService': getIt.isRegistered<SimpananService>(),
        'MasterService': getIt.isRegistered<MasterService>(),
        'LoanService': getIt.isRegistered<LoanService>(),
        'PembiayaanService': getIt.isRegistered<PembiayaanService>(),
        'SessionService': getIt.isRegistered<SessionService>(),
      };

  test('AppConfig mendaftarkan seluruh service', () {
    expect(registered().entries.where((e) => !e.value).map((e) => e.key), isEmpty);
  });

  test('SessionService memakai UserService dan SessionStorage yang sama', () {
    final session = getIt.get<SessionService>();
    expect(identical(session.service, getIt.get<UserService>()), isTrue);
    expect(identical(session.storage, getIt.get<SessionStorage>()), isTrue);
  });

  test('setiap getIt.get<T>() di lib/ merujuk ke tipe yang terdaftar', () {
    final used = <String>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      for (final m in RegExp(r'getIt\.get<(\w+)>').allMatches(entity.readAsStringSync())) {
        used.add(m.group(1)!);
      }
    }
    expect(used, isNotEmpty, reason: 'pola pencarian tidak menemukan apa pun');

    final known = registered();
    final missing = used.where((t) => known[t] != true).toList()..sort();
    expect(missing, isEmpty, reason: 'dipakai binding tetapi tidak terdaftar di AppConfig: $missing');
  });
}
