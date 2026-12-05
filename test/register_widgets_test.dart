import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:koperasi/app/data/local/session_storage.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';
import 'package:koperasi/app/core/components/error_retry_view.dart';
import 'package:koperasi/app/modules/register/controllers/terms_agreement_controller.dart';
import 'package:koperasi/app/modules/register/models/bank.dart';
import 'package:koperasi/app/modules/register/models/terms_conditions.dart';
import 'package:koperasi/app/modules/register/views/terms_agreement_view.dart';
import 'package:koperasi/app/modules/register/views/widgets/bank_picker_sheet.dart';
import 'package:koperasi/app/modules/register/views/widgets/terms_sheet.dart';

import 'helpers/fake_api.dart';
import 'helpers/test_storage.dart';

const _terms = {
  'data': {
    'uuid': 'u',
    'title': 'Syarat dan Ketentuan Keanggotaan Koperasi',
    'version': '1.0',
    'content': '### 1. Ketentuan Umum\nIsi umum.\n\n### 2. Kerahasiaan Data\nIsi data.',
  }
};

void main() {
  late SessionStorage storage;

  setUp(() async {
    storage = await newSessionStorage();
  });
  tearDown(() {
    Get.reset();
  });

  Future<void> pumpTall(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: w)));
  }

  group('BankPickerSheet', () {
    BankPickerSheet sheet({
      required RxList<Bank> banks,
      required RxBool loading,
      required RxnString error,
      VoidCallback? onRetry,
      ValueChanged<Bank>? onSelected,
    }) =>
        BankPickerSheet(
          banks: banks,
          isLoading: loading,
          error: error,
          onRetry: onRetry ?? () {},
          onSelected: onSelected ?? (_) {},
          onClose: () {},
        );

    testWidgets('memuat → shimmer; data tiba → daftar; cari & pilih', (tester) async {
      final banks = <Bank>[].obs;
      final loading = true.obs;
      final error = RxnString();
      Bank? picked;
      await pumpTall(tester, sheet(banks: banks, loading: loading, error: error, onSelected: (b) => picked = b));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ShimmerBox), findsWidgets);
      expect(find.text('Bank BCA'), findsNothing);

      banks.assignAll(const [Bank(namaBank: 'Bank BCA'), Bank(namaBank: 'Bank Mandiri'), Bank(namaBank: 'Bank BRI')]);
      loading.value = false;
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ShimmerBox), findsNothing);
      expect(find.text('Bank BCA'), findsOneWidget);
      expect(find.text('Bank Mandiri'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'mandiri');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Bank BCA'), findsNothing);
      expect(find.text('Bank Mandiri'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Bank tidak ditemukan'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'bri');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Bank BRI'));
      expect(picked?.namaBank, 'Bank BRI');
    });

    testWidgets('gagal → pesan + Coba Lagi memanggil onRetry', (tester) async {
      final error = RxnString('Token otorisasi tidak ditemukan.');
      var retried = 0;
      await pumpTall(
        tester,
        sheet(banks: <Bank>[].obs, loading: false.obs, error: error, onRetry: () => retried++),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ErrorRetryView), findsOneWidget);
      expect(find.text('Token otorisasi tidak ditemukan.'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      expect(retried, 1);
    });
  });

  testWidgets('TermsSheet: judul, versi, dan bagian bernomor dari API', (tester) async {
    final terms = TermsConditions.fromJson(Map<String, dynamic>.from(_terms['data'] as Map));
    await pumpTall(tester, TermsSheet(terms: terms, onClose: () {}));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Syarat dan Ketentuan Keanggotaan Koperasi • Versi 1.0'), findsOneWidget);
    expect(find.text('1. Ketentuan Umum'), findsOneWidget); // nomor dari sheet, bukan dobel
    expect(find.text('2. Kerahasiaan Data'), findsOneWidget);
    expect(find.text('Isi umum.'), findsOneWidget);
  });

  group('TermsAgreementView', () {
    testWidgets('shimmer → "Lihat detail"; setuju mengaktifkan tombol kirim', (tester) async {
      final gate = Completer<void>();
      String? path;
      final api = buildApi(storage, (http.Request req) async {
        path = req.url.path;
        await gate.future;
        return jsonResponse(200, Map<String, dynamic>.from(_terms));
      });
      final c = Get.put(TermsAgreementController(registration: api.registration, master: api.master));
      await pumpTall(tester, const TermsAgreementView());
      await tester.pump();

      expect(find.byType(ShimmerBox), findsOneWidget);
      expect(find.text('Lihat detail'), findsNothing);
      expect(c.canSubmit, isFalse);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(path, '/api/v1/terms-conditions/active');
      expect(find.text('Lihat detail'), findsOneWidget);
      expect(c.terms.value?.version, '1.0');

      c.toggleAgreed(true);
      expect(c.agreed.value, isTrue);
      expect(c.canSubmit, isTrue);
    });

    testWidgets('gagal → pesan + Coba lagi; tidak bisa menyetujui sebelum termuat', (tester) async {
      var fail = true;
      final api = buildApi(storage, (_) async => fail
          ? jsonResponse(500, {'error': {'code': 'X', 'message': 'Server bermasalah'}})
          : jsonResponse(200, Map<String, dynamic>.from(_terms)));
      final c = Get.put(TermsAgreementController(registration: api.registration, master: api.master));
      await pumpTall(tester, const TermsAgreementView());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Server bermasalah Coba lagi'), findsOneWidget);
      c.toggleAgreed(true);
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.agreed.value, isFalse, reason: 'tidak boleh menyetujui teks yang belum dimuat');
      expect(c.canSubmit, isFalse);

      // Server pulih → ketuk "Coba lagi".
      fail = false;
      await tester.tap(find.text('Server bermasalah Coba lagi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Lihat detail'), findsOneWidget);
      c.toggleAgreed(true);
      expect(c.agreed.value, isTrue);
    });

    testWidgets('404 (belum ada S&K aktif) → pesan tersedia, tidak bisa kirim', (tester) async {
      final api = buildApi(storage, (_) async => jsonResponse(404, {
            'error': {'code': 'NOT_FOUND', 'message': 'Syarat dan ketentuan aktif tidak ditemukan.'}
          }));
      final c = Get.put(TermsAgreementController(registration: api.registration, master: api.master));
      await pumpTall(tester, const TermsAgreementView());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(c.terms.value, isNull);
      expect(find.text('Syarat dan ketentuan belum tersedia. Coba lagi'), findsOneWidget);
      expect(c.canSubmit, isFalse);
    });
  });
}
