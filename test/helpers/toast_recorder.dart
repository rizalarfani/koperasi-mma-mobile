import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Satu panggilan `Fluttertoast.showToast` persis seperti yang diterima sisi
/// native plugin.
class RecordedToast {
  RecordedToast(this.args);

  final Map<String, dynamic> args;

  String get message => args['msg'] as String;

  /// Warna latar ARGB; `null` = gaya bawaan plugin (hitam).
  int? get backgroundColor => args['bgcolor'] as int?;
  int? get textColor => args['textcolor'] as int?;

  /// `short` atau `long`.
  String get length => args['length'] as String;
  String get gravity => args['gravity'] as String;
  int get seconds => args['time'] as int;
}

/// Menggantikan sisi native `fluttertoast` di tes dan merekam toast yang
/// ditampilkan. Pasang di awal tes, lepas lewat [dispose].
///
/// Tanpa perekam, panggilan toast di tes berakhir sebagai
/// `MissingPluginException` yang ditelan `AppUtils` (tidak mengganggu tes).
class ToastRecorder {
  ToastRecorder() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'showToast') {
        toasts.add(RecordedToast(Map<String, dynamic>.from(call.arguments as Map)));
      } else if (call.method == 'cancel') {
        cancels++;
      }
      return true;
    });
  }

  static const _channel = MethodChannel('PonnamKarthik/fluttertoast');

  final toasts = <RecordedToast>[];

  /// Berapa kali toast yang sedang tampil dibatalkan (toast baru menggantikan
  /// yang lama).
  int cancels = 0;

  List<String> get messages => [for (final t in toasts) t.message];

  void dispose() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  }

  /// Plugin menahan `Future.delayed` selama durasi toast; di `testWidgets`
  /// timer itu harus habis sebelum tes selesai.
  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));
}
