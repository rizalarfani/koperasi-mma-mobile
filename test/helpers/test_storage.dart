import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:koperasi/app/data/local/session_storage.dart';

int _counter = 0;

/// `SessionStorage` bersih untuk tiap tes (container GetStorage unik,
/// disimpan di folder sementara; path_provider di-mock).
Future<SessionStorage> newSessionStorage() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = await Directory.systemTemp.createTemp('koperasi_test_');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => dir.path,
  );
  final name = 'session_test_${_counter++}';
  await GetStorage.init(name);
  return SessionStorage(box: GetStorage(name));
}
