import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/core/components/confirm_sheet.dart';
import 'package:koperasi/app/core/components/summary_box.dart';
import 'package:koperasi/app/core/components/process_tracker.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
import 'package:koperasi/app/modules/loan/models/loan_record.dart';
import 'package:koperasi/app/modules/loan/utils/loan_process.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final x = _luminance(a), y = _luminance(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

LoanRecord _record(
  String status, {
  String? note,
  List<String> installments = const [],
  String? submitted = '2026-10-20 14:00:00',
}) => LoanRecord.fromJson({
  'status_pengajuan': status,
  'keterangan_approval': note,
  'tanggal_pengajuan': submitted,
  'angsuran': [
    for (var i = 0; i < installments.length; i++)
      {'bulan_ke': i + 1, 'status_pembayaran': installments[i]},
  ],
});

List<(String, ProcessStepState)> _shape(List<ProcessStep> steps) => [
  for (final s in steps) (s.title, s.state),
];

void main() {
  group('Kontras token warna (WCAG)', () {
    final text = <String, Color>{
      'hint': AppColors.textPlaceholder,
      'teks sekunder': AppColors.textSecondary,
      'warning': AppColors.warning,
      'gold': AppColors.accentGold,
      'error': AppColors.error,
      'success': AppColors.success,
    };
    for (final e in text.entries) {
      test('${e.key} sebagai teks di putih ≥ 4,5:1', () {
        expect(
          _contrast(e.value, AppColors.surface),
          greaterThanOrEqualTo(4.5),
        );
      });
    }

    test('teks putih di toast warning ≥ 4,5:1', () {
      expect(
        _contrast(Colors.white, AppColors.warning),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('garis kolom input ≥ 3:1', () {
      expect(
        _contrast(AppColors.inputBorder, AppColors.surface),
        greaterThanOrEqualTo(3),
      );
    });
  });

  group('loanProcessSteps', () {
    const done = ProcessStepState.done;
    const active = ProcessStepState.active;
    const pending = ProcessStepState.pending;

    test('menunggu: persetujuan sedang berjalan', () {
      final steps = loanProcessSteps(_record('Menunggu Persetujuan'));
      expect(_shape(steps), [
        ('Diajukan', done),
        ('Persetujuan', active),
        ('Pembayaran angsuran', pending),
        ('Pinjaman lunas', pending),
      ]);
      expect(steps[0].date, '20 Okt 2026');
      expect(steps[1].detail, 'Menunggu persetujuan koperasi');
      expect(steps[2].detail, 'Dipotong dari gaji');
    });

    test('disetujui: angsuran berjalan dengan hitungan dari jadwal', () {
      final steps = loanProcessSteps(
        _record(
          'Disetujui',
          note: 'Oke',
          installments: ['Lunas', 'Belum Bayar', 'Belum Bayar'],
        ),
      );
      expect(_shape(steps), [
        ('Diajukan', done),
        ('Disetujui', done),
        ('Pembayaran angsuran', active),
        ('Pinjaman lunas', pending),
      ]);
      expect(steps[1].detail, 'Catatan koperasi: Oke');
      expect(steps[2].detail, 'Dipotong dari gaji · 1 dari 3 lunas');
    });

    test('disetujui tanpa jadwal: tidak mengarang hitungan', () {
      expect(
        loanProcessSteps(_record('Disetujui'))[2].detail,
        'Dipotong dari gaji',
      );
    });

    test('lunas: semua selesai', () {
      final steps = loanProcessSteps(_record('Lunas'));
      expect(steps.map((s) => s.state), everyElement(done));
    });

    test('ditolak: proses berhenti dengan catatan', () {
      final steps = loanProcessSteps(_record('Ditolak', note: 'Plafon penuh'));
      expect(_shape(steps), [
        ('Diajukan', done),
        ('Ditolak', ProcessStepState.failed),
      ]);
      expect(steps.last.detail, 'Catatan koperasi: Plafon penuh');
    });

    test(
      'diproses tanpa jadwal masih tahap persetujuan; dengan jadwal berjalan',
      () {
        expect(loanProcessSteps(_record('Diproses'))[1].state, active);
        expect(
          loanProcessSteps(
            _record('Diproses', installments: ['Belum Bayar']),
          )[2].state,
          active,
        );
      },
    );

    test(
      'status tak dikenal dan tanpa tanggal: tidak crash, tanpa tebakan',
      () {
        final steps = loanProcessSteps(_record('Aneh', submitted: null));
        expect(steps[0].date, isNull);
        expect(steps[1].state, pending);
        expect(steps[1].detail, 'Aneh');
      },
    );

    test('cara bayar lain bisa diganti', () {
      expect(
        loanProcessSteps(
          _record('Disetujui'),
          paymentNote: 'Cara bayar: Tunai',
        )[2].detail,
        'Cara bayar: Tunai',
      );
    });
  });

  testWidgets('ProcessTracker: judul, tanggal, rincian; muat di layar sempit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProcessTracker(
            steps: [
              ProcessStep(
                title: 'Diajukan',
                state: ProcessStepState.done,
                date: '20 Okt 2026',
              ),
              ProcessStep(
                title: 'Pembayaran angsuran dengan judul yang panjang sekali',
                state: ProcessStepState.active,
                detail: 'Dipotong dari gaji · 1 dari 36 lunas',
              ),
              ProcessStep(title: 'Ditolak', state: ProcessStepState.failed),
            ],
          ),
        ),
      ),
    );

    expect(find.text('20 Okt 2026'), findsOneWidget);
    expect(find.text('Dipotong dari gaji · 1 dari 36 lunas'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    // Pembaca layar mendengar keadaan tiap langkah, tidak hanya warna.
    expect(find.bySemanticsLabel(RegExp('selesai')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('sedang berjalan')), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('SummaryBox: nilai menempel di tepi kanan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SummaryBox(
            rows: [('Biaya admin', 'Rp. 20'), ('Rekening tujuan', 'Bank')],
          ),
        ),
      ),
    );
    final box = tester.getRect(find.byType(SummaryBox));
    for (final value in ['Rp. 20', 'Bank']) {
      // 14 padding kotak + 1 garis tepi.
      expect(tester.getRect(find.text(value)).right, box.right - 15);
    }
  });

  group('ConfirmSheet', () {
    tearDown(Get.reset);

    Future<List<int>> pumpSheet(WidgetTester tester, {Size? size}) async {
      if (size != null) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final taps = <int>[];
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ConfirmSheet(
                title: 'Konfirmasi setoran',
                highlight: const ('Setoran per bulan', 'Rp. 100.000'),
                rows: const [
                  ('Jenis simpanan', 'Simpanan Hari Raya'),
                  ('Kategori', 'Sukarela'),
                ],
                note: 'Mulai berlaku setelah disetujui koperasi.',
                onContinue: () => taps.add(1),
              ),
            ),
          ),
        ),
      );
      return taps;
    }

    testWidgets('angka utama, ringkasan, catatan; tanpa kolom PIN', (
      tester,
    ) async {
      await pumpSheet(tester);
      expect(find.text('Rp. 100.000'), findsOneWidget);
      expect(find.text('Setoran per bulan'), findsOneWidget);
      expect(find.text('Simpanan Hari Raya'), findsOneWidget);
      expect(
        find.text('Mulai berlaku setelah disetujui koperasi.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('Lanjutkan memanggil onContinue', (tester) async {
      final taps = await pumpSheet(tester);
      await tester.tap(find.text('Lanjutkan'));
      expect(taps, [1]);
    });

    testWidgets('layar 320 tidak overflow', (tester) async {
      await pumpSheet(tester, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
    });
  });
}
