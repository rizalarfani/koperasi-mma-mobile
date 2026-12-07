import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/utils/app_utils.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_simulation_controller.dart';
import 'package:koperasi/app/modules/loan/models/loan_product.dart';
import 'package:koperasi/app/modules/loan/models/loan_simulation.dart';
import 'package:koperasi/app/modules/loan/controllers/loan_apply_controller.dart';
import 'package:koperasi/app/data/network/api_client.dart';
import 'package:koperasi/app/services/loan_service.dart';
import 'package:koperasi/app/modules/loan/dto/simulasi_pinjaman_dto.dart';
import 'package:koperasi/app/core/utils/rupiah_input_formatter.dart';
import 'package:koperasi/app/modules/loan/views/loan_result_view.dart';
import 'package:koperasi/app/modules/loan/views/loan_simulation_view.dart';

const _flat = LoanProduct(
  uuid: 'uuid-reguler',
  name: 'Reguler',
  annualRatePercent: 12,
  interestType: InterestType.flat,
  minAmount: 1000000,
  maxAmount: 50000000,
  adminFeePercent: 1,
  tenors: [6, 12, 24],
);

const _effective = LoanProduct(
  uuid: 'uuid-darurat',
  name: 'Darurat',
  annualRatePercent: 12,
  interestType: InterestType.effective,
  minAmount: 500000,
  maxAmount: 5000000,
  adminFeePercent: 0.5,
  tenors: [3, 12],
);

/// Rumus yang sama dengan server (flat / anuitas), dibulatkan ke rupiah.
/// Dipakai tes untuk memalsukan jawaban `POST /pinjaman/simulasi`.
LoanSimulation? _calc({
  required LoanProduct product,
  required int amount,
  required int tenorMonths,
}) {
  if (tenorMonths <= 0 || !product.tenors.contains(tenorMonths)) return null;
  if (amount < product.minAmount || amount > product.maxAmount) return null;
  final r = product.annualRatePercent / 100 / 12;
  final double installment = switch (product.interestType) {
    InterestType.flat => (amount + amount * r * tenorMonths) / tenorMonths,
    InterestType.effective =>
      r == 0
          ? amount / tenorMonths
          : amount * r / (1 - math.pow(1 + r, -tenorMonths)),
  };
  final monthly = installment.round();
  final total = monthly * tenorMonths;
  final adminFee = (amount * product.adminFeePercent / 100).round();
  final int firstPrincipal;
  final int firstInterest;
  if (product.interestType == InterestType.flat) {
    firstPrincipal = (amount / tenorMonths).round();
    firstInterest = monthly - firstPrincipal;
  } else {
    firstInterest = (amount * r).round();
    firstPrincipal = monthly - firstInterest;
  }
  return LoanSimulation(
    product: product,
    principal: amount,
    tenorMonths: tenorMonths,
    monthlyInstallment: monthly,
    totalInterest: total - amount,
    adminFee: adminFee,
    totalPayment: total,
    netDisbursed: amount - adminFee,
    installmentPrincipal: firstPrincipal,
    installmentInterest: firstInterest,
    payrollDeduction: monthly,
  );
}

/// LoanService palsu tanpa jaringan: produk dari daftar, simulasi dari [_calc].
class _FakeLoanService implements LoanService {
  _FakeLoanService(this.products);
  final List<LoanProduct> products;

  @override
  ApiClient get client => throw UnimplementedError();

  @override
  Future<List<LoanProduct>> getProducts() async => products;

  @override
  Future<LoanSimulation> simulate(
    LoanProduct product,
    SimulasiPinjamanDto dto,
  ) async => _calc(
    product: product,
    amount: dto.nominal,
    tenorMonths: dto.tenorBulan,
  )!;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Rute hasil dengan binding seperti `LoanResultBinding` (tanpa getIt).
GetPage<dynamic> _resultPage() => GetPage(
  name: '/loan-result',
  page: () => const LoanResultView(),
  binding: BindingsBuilder(() {
    final args = Get.arguments;
    Get.put(
      LoanApplyController(
        service: _FakeLoanService(const []),
        simulation: args is LoanSimulation ? args : null,
      ),
    );
  }),
);

/// Controller dengan service palsu dan tanpa jeda debounce.
LoanSimulationController _ctrl(List<LoanProduct> products) =>
    LoanSimulationController(
      service: _FakeLoanService(products),
      debounce: Duration.zero,
    );

extension _Pick on LoanSimulationController {
  /// Memilih produk berdasarkan nama (produk harus sudah termuat).
  void pick(String name) =>
      selectProduct(products.firstWhereOrNull((p) => p.name == name));
}

void main() {
  group('RupiahInputFormatter', () {
    TextEditingValue fmt(String text) => RupiahInputFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    test(
      'memberi pemisah ribuan',
      () => expect(fmt('10000000').text, '10.000.000'),
    );
    test(
      'membuang huruf dan simbol',
      () => expect(fmt('Rp 1a2b3').text, '123'),
    );
    test('membuang nol di depan', () => expect(fmt('0005').text, '5'));
    test(
      'membatasi jumlah digit',
      () => expect(fmt('1' * 20).text.replaceAll('.', '').length, 12),
    );
    test('kosong tetap kosong', () => expect(fmt('').text, ''));
    test('parse: angka, kosong, dan non-angka', () {
      expect(RupiahInputFormatter.parse('10.000.000'), 10000000);
      expect(RupiahInputFormatter.parse(''), isNull);
      expect(RupiahInputFormatter.parse('abc'), isNull);
    });
    test('format sama dengan hasil mengetik', () {
      expect(RupiahInputFormatter.format(0), '0');
      expect(RupiahInputFormatter.format(999), '999');
      expect(RupiahInputFormatter.format(200000), '200.000');
      expect(RupiahInputFormatter.format(1000000), fmt('1000000').text);
      expect(RupiahInputFormatter.parse(RupiahInputFormatter.format(123456789)), 123456789);
    });
  });

  group('LoanSimulationController.submit', () {
    tearDown(Get.reset);

    testWidgets('input belum lengkap → tidak pindah halaman', (tester) async {
      final c = Get.put(_ctrl(const [_flat]));
      await tester.pumpWidget(
        GetMaterialApp(
          home: const LoanSimulationView(),
          getPages: [_resultPage()],
        ),
      );
      c.pick('Reguler');
      c.submit();
      await tester.pumpAndSettle();
      expect(find.byType(LoanResultView), findsNothing);
    });

    testWidgets('input valid → buka hasil dengan argumen simulasi', (
      tester,
    ) async {
      final c = Get.put(_ctrl(const [_flat]));
      await tester.pumpWidget(
        GetMaterialApp(
          home: const LoanSimulationView(),
          getPages: [_resultPage()],
        ),
      );
      c.pick('Reguler');
      c.selectTenor('12 Bulan');
      c.amountC.text = '12.000.000';
      c.onAmountChanged(c.amountC.text);
      await tester.pump(); // jawaban simulasi (async)
      c.submit();
      await tester.pumpAndSettle();
      expect(find.byType(LoanResultView), findsOneWidget);
      expect(Get.arguments, same(c.result.value));
    });
  });

  group('LoanSimulationView', () {
    tearDown(Get.reset);

    Future<LoanSimulationController> pumpView(
      WidgetTester tester, {
      List<LoanProduct> products = const [_flat, _effective],
      double width = 320,
      double height = 640,
    }) async {
      tester.view.physicalSize = Size(width * 3, height * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final c = Get.put(_ctrl(products));
      await tester.pumpWidget(
        GetMaterialApp(
          home: const LoanSimulationView(),
          getPages: [_resultPage()],
        ),
      );
      return c;
    }

    /// Mengetuk seperti pengguna: gulirkan dulu ke area yang terlihat (di atas
    /// bilah bawah), baru ketuk.
    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> chooseProduct(WidgetTester tester, String name) =>
        tapText(tester, name);

    ElevatedButton submitButton(WidgetTester tester) =>
        tester.widget<ElevatedButton>(find.byType(ElevatedButton));

    testWidgets(
      'tombol Hitung Simulasi nonaktif sampai semua terisi; layar sempit tanpa overflow',
      (tester) async {
        final c = await pumpView(tester);
        expect(submitButton(tester).onPressed, isNull);

        c.pick('Reguler');
        c.selectTenor('12 Bulan');
        await tester.pump();
        await tester.enterText(find.byType(TextField).first, '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)

        expect(c.amountC.text, '12.000.000');
        expect(find.text('Metode bunga'), findsOneWidget); // ketentuan terbuka
        expect(submitButton(tester).onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    group('pilihan produk', () {
      testWidgets('berupa kartu yang bisa diketuk, bukan dropdown', (
        tester,
      ) async {
        await pumpView(tester);
        expect(find.byType(DropdownButtonFormField<String>), findsNothing);
        expect(find.byType(DropdownButton<String>), findsNothing);
        expect(find.text('Reguler'), findsOneWidget);
        expect(find.text('Darurat'), findsOneWidget);
      });

      testWidgets('kartu menampilkan bunga, plafon maksimum, dan rentang tenor '
          'sebelum dipilih', (tester) async {
        await pumpView(tester);
        expect(find.text('12%'), findsNWidgets(2));
        expect(find.text('per tahun'), findsNWidgets(2));
        expect(find.text('Hingga Rp. 50.000.000'), findsOneWidget);
        expect(find.text('Hingga Rp. 5.000.000'), findsOneWidget);
        expect(find.text('Tenor 6–24 bulan'), findsOneWidget);
        expect(find.text('Tenor 3–12 bulan'), findsOneWidget);
        // Ketentuan lengkap belum terbuka.
        expect(find.text('Metode bunga'), findsNothing);
        expect(find.text('Biaya admin'), findsNothing);
      });

      testWidgets('ringkasan kartu rapat di bawah nama (kolom bunga tidak '
          'mendorongnya turun)', (tester) async {
        await pumpView(tester);
        final nameBottom = tester.getRect(find.text('Reguler')).bottom;
        final summaryTop = tester
            .getRect(find.text('Hingga Rp. 50.000.000'))
            .top;
        // Jarak nama → ringkasan hanya spasi 4; bukan setinggi kolom bunga.
        expect(summaryTop - nameBottom, lessThanOrEqualTo(6));
      });

      testWidgets('mengetuk kartu memilih produk dan membuka ketentuannya', (
        tester,
      ) async {
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');

        expect(c.selectedProduct.value!.name, 'Reguler');
        expect(find.text('Metode bunga'), findsOneWidget);
        expect(find.text('Flat'), findsOneWidget);
        expect(find.text('Bunga tetap setiap bulan'), findsOneWidget);
        expect(find.text('Biaya admin'), findsOneWidget);
        expect(find.text('1%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hanya produk terpilih yang terbuka; ganti produk menutup '
          'yang lama', (tester) async {
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await chooseProduct(tester, 'Darurat');

        expect(c.selectedProduct.value!.name, 'Darurat');
        expect(find.text('Metode bunga'), findsOneWidget);
        expect(find.text('Efektif (Anuitas)'), findsOneWidget);
        expect(find.text('0,5%'), findsOneWidget);
        expect(find.text('Flat'), findsNothing);
      });

      testWidgets('mengetuk kartu yang sudah terpilih tidak membatalkannya', (
        tester,
      ) async {
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await chooseProduct(tester, 'Reguler');
        expect(c.selectedProduct.value!.name, 'Reguler');
        expect(find.text('Metode bunga'), findsOneWidget);
      });

      testWidgets('status terpilih dibaca pembaca layar sebagai radio', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpView(tester);
        expect(
          tester.getSemantics(find.text('Reguler')),
          containsSemantics(
            hasCheckedState: true,
            isChecked: false,
            isInMutuallyExclusiveGroup: true,
          ),
        );

        await chooseProduct(tester, 'Reguler');
        expect(
          tester.getSemantics(find.text('Reguler')),
          containsSemantics(hasCheckedState: true, isChecked: true),
        );
        expect(
          tester.getSemantics(find.text('Darurat')),
          containsSemantics(hasCheckedState: true, isChecked: false),
        );
        handle.dispose();
      });

      testWidgets('daftar produk kosong → pesan, tidak crash', (tester) async {
        await pumpView(tester, products: const []);
        expect(find.text('Produk pinjaman belum tersedia.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tenor satu pilihan atau kosong → rentang tetap wajar', (
        tester,
      ) async {
        const single = LoanProduct(
          name: 'Satu',
          annualRatePercent: 7.5,
          interestType: InterestType.flat,
          minAmount: 1000000,
          maxAmount: 2000000,
          adminFeePercent: 0,
          tenors: [12],
        );
        const none = LoanProduct(
          name: 'Kosong',
          annualRatePercent: 0,
          interestType: InterestType.flat,
          minAmount: 1000000,
          maxAmount: 2000000,
          adminFeePercent: 0,
          tenors: [],
        );
        final c = await pumpView(tester, products: const [single, none]);
        expect(find.text('Tenor 12 bulan'), findsOneWidget);
        expect(find.text('Tenor -'), findsOneWidget);
        expect(find.text('7,5%'), findsOneWidget);

        await chooseProduct(tester, 'Kosong'); // tanpa chip, tanpa crash
        expect(c.selectedProduct.value!.name, 'Kosong');
        expect(find.text('bulan'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });

    group('pilihan tenor', () {
      testWidgets('sebelum produk dipilih → petunjuk, belum ada chip', (
        tester,
      ) async {
        await pumpView(tester);
        expect(
          find.text('Pilih produk pinjaman untuk melihat pilihan tenor.'),
          findsOneWidget,
        );
        expect(find.text('bulan'), findsNothing);
      });

      testWidgets('memilih produk menampilkan chip tenor produk itu', (
        tester,
      ) async {
        await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        expect(
          find.text('Pilih produk pinjaman untuk melihat pilihan tenor.'),
          findsNothing,
        );
        for (final t in ['6', '12', '24']) {
          expect(find.text(t), findsOneWidget, reason: 'tenor $t');
        }
        expect(find.text('bulan'), findsNWidgets(3));
      });

      testWidgets('mengetuk chip memilih tenor dan menandainya terpilih', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        expect(c.tenor.value, isNull);

        await tapText(tester, '12');
        await tester.pumpAndSettle();
        expect(c.tenor.value, 12);
        expect(
          tester.getSemantics(find.text('12')),
          containsSemantics(isSelected: true, isButton: true),
        );
        expect(
          tester.getSemantics(find.text('6')),
          containsSemantics(isSelected: false, isButton: true),
        );

        await tapText(tester, '24');
        await tester.pumpAndSettle();
        expect(c.tenor.value, 24);
        handle.dispose();
      });

      testWidgets('ganti produk: chip tenor ikut berganti dan pilihan yang '
          'tak berlaku dilepas', (tester) async {
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '24');
        await tester.pumpAndSettle();
        expect(c.tenor.value, 24);

        await chooseProduct(tester, 'Darurat'); // tenor 3 dan 12 saja
        expect(c.tenor.value, isNull);
        expect(find.text('24'), findsNothing);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
      });

      testWidgets('ganti produk: tenor yang masih berlaku tetap terpilih', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '12');
        await tester.pumpAndSettle();

        await chooseProduct(tester, 'Darurat');
        expect(c.tenor.value, 12);
        expect(
          tester.getSemantics(find.text('12')),
          containsSemantics(isSelected: true),
        );
        handle.dispose();
      });

      testWidgets('4 chip di layar 320 → 2×2 sama lebar, mengisi penuh baris', (
        tester,
      ) async {
        const four = LoanProduct(
          name: 'Empat',
          annualRatePercent: 12,
          interestType: InterestType.flat,
          minAmount: 1000000,
          maxAmount: 50000000,
          adminFeePercent: 1,
          tenors: [6, 12, 24, 36],
        );
        await pumpView(tester, products: const [four]);
        await chooseProduct(tester, 'Empat');

        final r = [
          for (final t in ['6', '12', '24', '36'])
            tester.getRect(
              find.ancestor(of: find.text(t), matching: find.byType(InkWell)),
            ),
        ];
        expect(r[0].top, r[1].top);
        expect(r[2].top, r[3].top);
        expect(r[2].top, greaterThan(r[0].top)); // baris kedua, bukan 3+1
        for (final rect in r) {
          expect(rect.width, closeTo(r[0].width, 0.01));
          expect(rect.height, greaterThanOrEqualTo(48)); // target sentuh
        }
        expect(r[0].left, closeTo(20, 0.01));
        expect(r[1].right, closeTo(300, 0.01)); // 320 − padding 20
        expect(tester.takeException(), isNull);
      });

      testWidgets('4 chip di layar 360 → satu baris', (tester) async {
        const four = LoanProduct(
          name: 'Empat',
          annualRatePercent: 12,
          interestType: InterestType.flat,
          minAmount: 1000000,
          maxAmount: 50000000,
          adminFeePercent: 1,
          tenors: [6, 12, 24, 36],
        );
        await pumpView(tester, products: const [four], width: 360);
        await chooseProduct(tester, 'Empat');

        final r = [
          for (final t in ['6', '12', '24', '36'])
            tester.getRect(
              find.ancestor(of: find.text(t), matching: find.byType(InkWell)),
            ),
        ];
        expect(r.map((e) => e.top).toSet(), hasLength(1));
        for (final rect in r) {
          expect(rect.width, greaterThanOrEqualTo(72));
        }
        expect(r[3].right, closeTo(340, 0.01)); // 360 − padding 20
      });
    });

    group('panel bawah', () {
      testWidgets('petunjuk mengikuti langkah, lalu estimasi angsuran muncul', (
        tester,
      ) async {
        await pumpView(tester);
        expect(
          find.text('Pilih produk pinjaman terlebih dahulu.'),
          findsOneWidget,
        );

        await chooseProduct(tester, 'Reguler');
        expect(find.text('Isi jumlah pinjaman.'), findsOneWidget);

        // Nominal sah diketik langsung dari kosong: tak ada Rx yang berubah
        // (galat tetap null, hasil tetap null), jadi petunjuk hanya ikut
        // berubah bila panel mendengarkan controller teks nominal.
        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)
        expect(find.text('Isi jumlah pinjaman.'), findsNothing);
        expect(find.text('Pilih tenor pinjaman.'), findsOneWidget);
        expect(submitButton(tester).onPressed, isNull);

        await tapText(tester, '12');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)
        expect(find.text('Pilih tenor pinjaman.'), findsNothing);
        expect(find.text('Estimasi angsuran per bulan'), findsOneWidget);
        expect(find.text('Rp. 1.120.000'), findsOneWidget);
        expect(submitButton(tester).onPressed, isNotNull);
      });

      testWidgets('nominal di luar plafon → petunjuk menyesuaikan; setelah '
          'dibetulkan → minta tenor', (tester) async {
        await pumpView(tester);
        await chooseProduct(tester, 'Reguler');

        await tester.enterText(find.byType(TextField), '500000');
        await tester.pump();
        expect(
          find.text('Sesuaikan jumlah pinjaman dengan plafon.'),
          findsOneWidget,
        );
        expect(find.text('Minimal Rp. 1.000.000'), findsOneWidget); // di kolom

        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)
        expect(
          find.text('Sesuaikan jumlah pinjaman dengan plafon.'),
          findsNothing,
        );
        expect(find.text('Pilih tenor pinjaman.'), findsOneWidget);
      });

      testWidgets('estimasi hilang lagi saat nominal diubah jadi tak valid', (
        tester,
      ) async {
        await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '12');
        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)
        expect(find.text('Rp. 1.120.000'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '10');
        await tester.pump();
        expect(find.text('Estimasi angsuran per bulan'), findsNothing);
        expect(submitButton(tester).onPressed, isNull);
      });

      testWidgets('nominal estimasi tidak membungkus jadi dua baris di layar '
          'sempit', (tester) async {
        await pumpView(tester); // 320 lebar; font uji (Ahem) lebih lebar
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '12');
        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)

        // Satu baris poppinsBodyLarge = 16 × (24/16) = 24. Dua baris = 48.
        expect(
          tester.getSize(find.text('Rp. 1.120.000')).height,
          lessThanOrEqualTo(24.01),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('mengetuk Hitung Simulasi membuka hasil', (tester) async {
        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '12');
        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)

        await tester.tap(find.text('Hitung Simulasi'));
        await tester.pumpAndSettle();
        expect(find.byType(LoanResultView), findsOneWidget);
        expect(Get.arguments, same(c.result.value));
      });

      testWidgets('menempel di bawah layar dan tidak ikut tergulir', (
        tester,
      ) async {
        await pumpView(tester);
        final before = tester.getRect(find.text('Hitung Simulasi'));
        expect(before.bottom, lessThanOrEqualTo(640));

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pump();
        expect(tester.getRect(find.text('Hitung Simulasi')), before);
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.text('Hitung Simulasi'),
          ),
          findsNothing,
        );
      });
    });

    testWidgets(
      'teks sistem diperbesar 1,5× di layar sempit → tanpa overflow',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        final c = await pumpView(tester);
        await chooseProduct(tester, 'Reguler');
        await tapText(tester, '12');
        await tester.enterText(find.byType(TextField), '12000000');
        await tester.pump();
        await tester.pump(); // jawaban simulasi (async)

        expect(c.result.value, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('LoanResultView', () {
    tearDown(Get.reset);

    Future<void> openResult(WidgetTester tester, Object? args) async {
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
      // Pengganti LoanResultBinding (getIt tidak dipasang di tes).
      Get.put(
        LoanApplyController(
          service: _FakeLoanService(const []),
          simulation: args is LoanSimulation ? args : null,
        ),
      );
      Get.to(() => const LoanResultView(), arguments: args);
      await tester.pumpAndSettle();
    }

    LoanSimulation sim([
      LoanProduct product = _flat,
      int amount = 12000000,
      int months = 12,
    ]) => _calc(product: product, amount: amount, tenorMonths: months)!;

    testWidgets('rincian langsung terlihat tanpa diketuk; layar sempit tanpa '
        'overflow', (tester) async {
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await openResult(tester, sim());

      // Kartu utama + pill.
      expect(find.text('Angsuran per bulan'), findsOneWidget);
      expect(find.text('Reguler (Flat)'), findsOneWidget);
      expect(find.text('12 Bulan'), findsOneWidget);
      expect(find.text('12% / tahun'), findsOneWidget);
      // Pencairan.
      expect(find.text('Pencairan'), findsOneWidget);
      expect(find.text('Plafon pinjaman'), findsOneWidget);
      expect(find.text('Rp. 12.000.000'), findsOneWidget);
      expect(find.text('Biaya admin (1%)'), findsOneWidget);
      expect(find.text('- Rp. 120.000'), findsOneWidget);
      expect(find.text('Dana diterima'), findsOneWidget);
      expect(find.text('Rp. 11.880.000'), findsOneWidget);
      // Pembayaran.
      expect(find.text('Pembayaran'), findsOneWidget);
      expect(find.text('Rp. 1.120.000 × 12'), findsOneWidget);
      expect(find.text('Total bunga'), findsOneWidget);
      expect(find.text('Rp. 1.440.000'), findsOneWidget);
      expect(find.text('Potong gaji pertama'), findsOneWidget);
      expect(find.text('Total bayar'), findsOneWidget);
      expect(find.text('Rp. 13.440.000'), findsOneWidget);
      // Angsuran muncul di kartu utama dan di baris potong gaji.
      expect(find.text('Rp. 1.120.000'), findsNWidgets(2));
      // Tidak ada lagi pelipat rincian.
      expect(find.text('Rincian lengkap'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('efektif + bunga pecahan + biaya admin pecahan tampil '
        'dengan koma', (tester) async {
      const odd = LoanProduct(
        name: 'Pecahan',
        annualRatePercent: 7.5,
        interestType: InterestType.effective,
        minAmount: 1000000,
        maxAmount: 5000000,
        adminFeePercent: 0.5,
        tenors: [6],
      );
      await openResult(tester, sim(odd, 2000000, 6));
      expect(find.text('7,5% / tahun'), findsOneWidget);
      expect(find.text('Biaya admin (0,5%)'), findsOneWidget);
      expect(find.text('Pecahan (Efektif)'), findsOneWidget);
    });

    testWidgets('biaya admin 0% → potongan Rp. 0, dana diterima = plafon', (
      tester,
    ) async {
      const free = LoanProduct(
        name: 'Gratis',
        annualRatePercent: 12,
        interestType: InterestType.flat,
        minAmount: 1000000,
        maxAmount: 5000000,
        adminFeePercent: 0,
        tenors: [6],
      );
      await openResult(tester, sim(free, 2000000, 6));
      expect(find.text('Biaya admin (0%)'), findsOneWidget);
      expect(find.text('- Rp. 0'), findsOneWidget);
      expect(find.text('Rp. 2.000.000'), findsNWidgets(2)); // plafon + diterima
    });

    testWidgets(
      'nominal sangat besar: total tetap satu baris, tanpa overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        const big = LoanProduct(
          name: 'Jumbo',
          annualRatePercent: 12,
          interestType: InterestType.flat,
          minAmount: 1,
          maxAmount: 999999999999,
          adminFeePercent: 1,
          tenors: [36],
        );
        await openResult(tester, sim(big, 999999999999, 36));
        // Angka memakai FittedBox: tetap satu baris (poppinsBodyLarge = 24).
        final net = AppUtils.formatRupiah(
          sim(big, 999999999999, 36).netDisbursed,
        );
        expect(tester.getSize(find.text(net)).height, lessThanOrEqualTo(24.01));
        // Mengecil (bukan meluap): tepi kanan angka tidak melewati tepi
        // kartu (layar 320 − margin 20 − padding kartu 16 − padding total 12).
        expect(
          tester.getRect(find.text(net)).right,
          lessThanOrEqualTo(320 - 20),
        );
        expect(tester.getRect(find.text(net)).left, greaterThanOrEqualTo(20));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('tanpa argumen → pesan, tidak crash', (tester) async {
      await openResult(tester, null);
      expect(find.text('Hasil simulasi tidak ditemukan'), findsOneWidget);
    });

    testWidgets('Ubah Simulasi kembali ke halaman sebelumnya', (tester) async {
      final r = _calc(product: _flat, amount: 12000000, tenorMonths: 12)!;
      await openResult(tester, r);
      await tester.ensureVisible(find.text('Ubah Simulasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah Simulasi'));
      await tester.pumpAndSettle();
      expect(find.byType(LoanResultView), findsNothing);
    });

    testWidgets('aksi menempel di bawah: terlihat tanpa menggulir dan tidak '
        'ikut tergulir', (tester) async {
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final r = _calc(product: _flat, amount: 12000000, tenorMonths: 12)!;
      await openResult(tester, r);

      for (final label in ['Ajukan Pinjaman', 'Ubah Simulasi']) {
        expect(find.text(label), findsOneWidget);
        expect(tester.getRect(find.text(label)).bottom, lessThanOrEqualTo(640));
        // Bukan bagian isi yang bisa digulir.
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.text(label),
          ),
          findsNothing,
        );
      }

      final before = tester.getRect(find.text('Ajukan Pinjaman'));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pump();
      expect(tester.getRect(find.text('Ajukan Pinjaman')), before);
      expect(tester.takeException(), isNull);
    });
  });
}
