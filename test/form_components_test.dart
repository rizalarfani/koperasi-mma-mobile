import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:koperasi/app/core/components/action_card.dart';
import 'package:koperasi/app/core/components/amount_field.dart';
import 'package:koperasi/app/core/components/choice_card.dart';
import 'package:koperasi/app/core/components/filter_chip_bar.dart';
import 'package:koperasi/app/core/components/maroon_pattern.dart';
import 'package:koperasi/app/core/components/maroon_tab_header.dart';
import 'package:koperasi/app/core/components/photo_attachments.dart';
import 'package:koperasi/app/core/components/segmented_switch.dart';
import 'package:koperasi/app/core/theme/app_colors.dart';
import 'package:koperasi/app/core/utils/image_utils.dart';

PickedImage _png(String name) => PickedImage(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWMjWwAAAABJRU5ErkJggg==',
  ),
  filename: name,
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    ),
  );
}

void main() {
  group('AmountField', () {
    late TextEditingController controller;
    late List<String> changes;

    setUp(() {
      controller = TextEditingController();
      changes = [];
    });
    tearDown(() => controller.dispose());

    Widget field({String? error}) => AmountField(
      label: 'Setoran per bulan',
      controller: controller,
      onChanged: changes.add,
      errorText: error,
      presets: const [100000, 200000, 500000],
    );

    // Dibatasi ke deretan badge: teks yang sama juga ada di kolom input.
    Color badgeColor(WidgetTester tester, String label) => tester
        .widget<Material>(
          find
              .ancestor(
                of: find.descendant(
                  of: find.byType(Wrap),
                  matching: find.text(label),
                ),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;

    testWidgets('mengetik diberi pemisah ribuan dan dilaporkan', (
      tester,
    ) async {
      await _pump(tester, field());
      await tester.enterText(find.byType(TextField), '250000');
      expect(controller.text, '250.000');
      expect(changes.last, '250.000');
    });

    testWidgets('badge mengisi nominal; badge yang cocok jadi marun penuh', (
      tester,
    ) async {
      await _pump(tester, field());
      expect(badgeColor(tester, '200.000'), AppColors.surface);

      await tester.tap(find.text('200.000'));
      await tester.pump();
      expect(controller.text, '200.000');
      expect(changes.last, '200.000');
      expect(badgeColor(tester, '200.000'), AppColors.primary);
      expect(badgeColor(tester, '100.000'), AppColors.surface);

      // Mengetik nominal lain → tanda pindah/hilang.
      await tester.enterText(find.byType(TextField), '100000');
      await tester.pump();
      expect(badgeColor(tester, '100.000'), AppColors.primary);
      expect(badgeColor(tester, '200.000'), AppColors.surface);
    });

    testWidgets('tombol hapus hanya saat ada isi, dan mengosongkan', (
      tester,
    ) async {
      await _pump(tester, field());
      final clear = find.byTooltip('Hapus nominal').hitTestable();
      expect(clear, findsNothing);
      await tester.tap(find.text('500.000'));
      await tester.pump();
      await tester.tap(clear);
      await tester.pump();
      expect(controller.text, '');
      expect(changes.last, '');
      expect(clear, findsNothing);
    });

    testWidgets('garis bawah tidak bergeser saat nominal mulai diisi', (
      tester,
    ) async {
      await _pump(tester, field());
      final before = tester.getRect(find.byType(TextField)).bottom;
      final heightBefore = tester.getSize(find.byType(AmountField)).height;
      await tester.enterText(find.byType(TextField), '200000');
      await tester.pump();
      expect(tester.getRect(find.byType(TextField)).bottom, before);
      expect(tester.getSize(find.byType(AmountField)).height, heightBefore);
    });

    testWidgets('pesan galat tampil di bawah kolom', (tester) async {
      await _pump(tester, field(error: 'Isi nominal setoran per bulan.'));
      expect(find.text('Isi nominal setoran per bulan.'), findsOneWidget);
    });

    testWidgets('layar 320, teks besar, nominal panjang: tidak overflow', (
      tester,
    ) async {
      controller.text = '999.999.999.999';
      await _pump(tester, field(), size: const Size(320, 700), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });

    Widget maxField({
      ({String label, int value})? maxPreset = (label: 'Semua', value: 980000),
      String? helper = 'Maksimal Rp. 980.000',
      String? error,
    }) => AmountField(
      label: 'Nominal diterima',
      controller: controller,
      onChanged: changes.add,
      errorText: error,
      presets: const [100000],
      maxPreset: maxPreset,
      helperText: helper,
    );

    testWidgets('badge maksimal mengisi nilai batas dan jadi marun penuh', (
      tester,
    ) async {
      await _pump(tester, maxField());
      expect(badgeColor(tester, 'Semua'), AppColors.surface);

      await tester.tap(find.text('Semua'));
      await tester.pump();
      expect(controller.text, '980.000');
      expect(changes.last, '980.000');
      expect(badgeColor(tester, 'Semua'), AppColors.primary);
      expect(badgeColor(tester, '100.000'), AppColors.surface);

      // Nominal lain → "Semua" tidak lagi terpilih.
      await tester.enterText(find.byType(TextField), '979999');
      await tester.pump();
      expect(badgeColor(tester, 'Semua'), AppColors.surface);
    });

    testWidgets('badge maksimal disembunyikan bila batas ≤ 0 atau tidak ada', (
      tester,
    ) async {
      for (final preset in [
        (label: 'Semua', value: 0),
        (label: 'Semua', value: -5),
        null,
      ]) {
        await _pump(tester, maxField(maxPreset: preset));
        expect(find.text('Semua'), findsNothing, reason: '$preset');
      }
    });

    testWidgets(
      'tanpa badge sama sekali (tanpa presets dan maksimal) → tidak ada deretan',
      (tester) async {
        await _pump(
          tester,
          AmountField(
            label: 'Nominal',
            controller: controller,
            onChanged: (_) {},
          ),
        );
        expect(find.byType(Wrap), findsNothing);
      },
    );

    testWidgets('hanya badge maksimal (tanpa presets) tetap tampil', (
      tester,
    ) async {
      await _pump(
        tester,
        AmountField(
          label: 'Nominal',
          controller: controller,
          onChanged: (_) {},
          maxPreset: (label: 'Semua', value: 5000),
        ),
      );
      expect(find.text('Semua'), findsOneWidget);
    });

    testWidgets(
      'teks bantu tampil; digantikan galat; kembali setelah galat hilang',
      (tester) async {
        await _pump(tester, maxField());
        expect(find.text('Maksimal Rp. 980.000'), findsOneWidget);

        await _pump(
          tester,
          maxField(error: 'Maksimal Rp. 980.000, karena biaya'),
        );
        expect(find.text('Maksimal Rp. 980.000'), findsNothing);
        expect(find.text('Maksimal Rp. 980.000, karena biaya'), findsOneWidget);

        await _pump(tester, maxField());
        expect(find.text('Maksimal Rp. 980.000'), findsOneWidget);
      },
    );

    testWidgets(
      'tanpa teks bantu: deretan badge naik (tidak ada ruang kosong)',
      (tester) async {
        // Tinggi AmountField tak bisa diukur (Column mengisi ruang yang ada),
        // jadi bandingkan posisi deretan badge.
        await _pump(tester, maxField(helper: null));
        final without = tester.getTopLeft(find.byType(Wrap)).dy;
        await _pump(tester, maxField());
        final withHelper = tester.getTopLeft(find.byType(Wrap)).dy;
        expect(withHelper, greaterThan(without));
      },
    );
  });

  group('ChoiceCard', () {
    Widget card({
      bool selected = false,
      VoidCallback? onTap,
      String? subtitle = 'Sukarela',
    }) => ChoiceCard(
      icon: Icons.savings_outlined,
      title: 'Simpanan Sukarela',
      subtitle: subtitle,
      semanticLabel: 'Simpanan Sukarela (Sukarela)',
      selected: selected,
      onTap: onTap ?? () {},
    );

    Material surface(WidgetTester tester) => tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Simpanan Sukarela'),
            matching: find.byType(Material),
          )
          .first,
    );

    testWidgets('terpilih: marun penuh, teks putih, centang; tidak: putih', (
      tester,
    ) async {
      await _pump(tester, card());
      expect(surface(tester).color, AppColors.surface);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);

      await _pump(tester, card(selected: true));
      expect(surface(tester).color, AppColors.primary);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Simpanan Sukarela')).style!.color,
        Colors.white,
      );
    });

    testWidgets('ketuk memanggil onTap', (tester) async {
      var taps = 0;
      await _pump(tester, card(onTap: () => taps++));
      await tester.tap(find.text('Simpanan Sukarela'));
      expect(taps, 1);
    });

    testWidgets('tanpa subtitle tidak menampilkan baris kedua', (tester) async {
      await _pump(tester, card(subtitle: null));
      expect(find.text('Sukarela'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pembaca layar: tombol terpilih dalam kelompok, label khusus', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, card(selected: true));
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Simpanan Sukarela (Sukarela)'),
        ),
        containsSemantics(
          isButton: true,
          isSelected: true,
          label: 'Simpanan Sukarela (Sukarela)',
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('layar 320, teks besar, judul panjang: tidak overflow', (
      tester,
    ) async {
      await _pump(
        tester,
        ChoiceCard(
          icon: Icons.savings_outlined,
          title: 'Simpanan Hari Raya dan Qurban Keluarga Besar Koperasi',
          subtitle: 'Khusus',
          selected: true,
          onTap: () {},
        ),
        size: const Size(320, 600),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('FilterChipBar', () {
    const labels = ['Semua', 'Menunggu Persetujuan', 'Disetujui'];

    // Lebar layar cukup agar ketiga chip terbangun (daftar mendatar malas).
    Future<List<int>> pumpBar(WidgetTester tester, int selected) async {
      final taps = <int>[];
      await _pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: FilterChipBar(
            labels: labels,
            selectedIndex: selected,
            onSelected: taps.add,
          ),
        ),
        size: const Size(900, 300),
      );
      return taps;
    }

    Finder chipOf(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(Material))
        .first;

    Material chip(WidgetTester tester, String label) =>
        tester.widget<Material>(chipOf(label));

    testWidgets('chip aktif: marun penuh, teks putih, tanpa ikon centang', (
      tester,
    ) async {
      await pumpBar(tester, 1);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byType(Icon), findsNothing);
      expect(chip(tester, 'Menunggu Persetujuan').color, AppColors.primary);
      expect(
        tester.widget<Text>(find.text('Menunggu Persetujuan')).style!.color,
        Colors.white,
      );
      // Lainnya putih dengan teks gelap.
      expect(chip(tester, 'Semua').color, Colors.white);
      expect(
        tester.widget<Text>(find.text('Semua')).style!.color,
        AppColors.textDark,
      );
    });

    testWidgets('lebar chip sama dipilih atau tidak (tidak bergeser)', (
      tester,
    ) async {
      await pumpBar(tester, 0);
      final before = [for (final l in labels) tester.getSize(chipOf(l)).width];
      for (var selected = 1; selected < labels.length; selected++) {
        await pumpBar(tester, selected);
        expect(
          [for (final l in labels) tester.getSize(chipOf(l)).width],
          before,
          reason: 'dipilih: ${labels[selected]}',
        );
      }
    });

    testWidgets('ketuk melaporkan indeksnya', (tester) async {
      final taps = await pumpBar(tester, 0);
      await tester.tap(find.text('Disetujui'));
      await tester.tap(find.text('Semua'));
      expect(taps, [2, 0]);
    });

    testWidgets('pembaca layar: tombol dengan keadaan terpilih', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpBar(tester, 2);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Disetujui')),
        containsSemantics(
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Semua')),
        containsSemantics(
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('ActionCard', () {
    Future<List<String>> pumpCard(
      WidgetTester tester, {
      int count = 3,
      Size size = const Size(400, 900),
      double textScale = 1,
    }) async {
      final taps = <String>[];
      const labels = ['Setor Rutin', 'Tarik Dana', 'Simulasi Kredit Barang'];
      await _pump(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: ActionCard(
            items: [
              for (var i = 0; i < count; i++)
                ActionCardItem(
                  label: labels[i],
                  icon: const Icon(Icons.savings_outlined),
                  onTap: () => taps.add(labels[i]),
                ),
            ],
          ),
        ),
        size: size,
        textScale: textScale,
      );
      return taps;
    }

    testWidgets('n kotak dipisah n−1 garis; ketuk memanggil kotaknya', (
      tester,
    ) async {
      final taps = await pumpCard(tester);
      expect(find.byType(VerticalDivider), findsNWidgets(2));
      await tester.tap(find.text('Tarik Dana'));
      await tester.tap(find.text('Setor Rutin'));
      expect(taps, ['Tarik Dana', 'Setor Rutin']);
    });

    testWidgets('satu kotak: tanpa garis pemisah', (tester) async {
      await pumpCard(tester, count: 1);
      expect(find.byType(VerticalDivider), findsNothing);
      expect(find.text('Setor Rutin'), findsOneWidget);
    });

    testWidgets('kotak sama lebar dan sama tinggi walau label beda baris', (
      tester,
    ) async {
      await pumpCard(tester, size: const Size(320, 700));
      final tiles = find.byType(InkWell);
      expect(tiles, findsNWidgets(3));
      final sizes = [for (var i = 0; i < 3; i++) tester.getSize(tiles.at(i))];
      expect(sizes.map((e) => e.width).toSet().length, 1);
      expect(sizes.map((e) => e.height).toSet().length, 1);
    });

    testWidgets('ikon tidak dibacakan; labelnya yang terbaca', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCard(tester);
      expect(find.bySemanticsLabel('Setor Rutin'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ExcludeSemantics),
          matching: find.byIcon(Icons.savings_outlined),
        ),
        findsNWidgets(3),
      );
      semantics.dispose();
    });

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      await pumpCard(tester, size: const Size(320, 700), textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  });

  group('MaroonTabHeader', () {
    Future<void> pumpHeader(
      WidgetTester tester, {
      double? minHeight,
      Widget? child,
    }) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: minHeight == null
                  ? MaroonTabHeader(title: 'Simpanan', child: child)
                  : MaroonTabHeader(
                      title: 'Pinjaman',
                      minHeight: minHeight,
                      child: child,
                    ),
            ),
          ),
        ),
      );
    }

    testWidgets('latar setinggi minimal header Home; kotak layout lebih rendah '
        'sebesar overlap', (tester) async {
      await pumpHeader(tester);
      expect(tester.getSize(find.byType(MaroonPattern)).height, 192);
      expect(MaroonTabHeader.defaultMinHeight, 192);
      // Kartu aksi ditaruh di bawah kotak ini, jadi kotaknya tidak memuat
      // 50px terbawah latar.
      expect(
        tester.getSize(find.byType(MaroonTabHeader)).height,
        192 - MaroonTabHeader.overlap,
      );
    });

    testWidgets('latar menjulur overlap px ke bawah kotak header', (
      tester,
    ) async {
      await pumpHeader(tester);
      expect(
        tester.getRect(find.byType(MaroonPattern)).bottom,
        tester.getRect(find.byType(MaroonTabHeader)).bottom +
            MaroonTabHeader.overlap,
      );
      expect(
        tester.getRect(find.byType(MaroonPattern)).top,
        tester.getRect(find.byType(MaroonTabHeader)).top,
      );
    });

    testWidgets(
      'latar yang menjulur tidak dipotong (terlihat di balik kartu)',
      (tester) async {
        await pumpHeader(tester);
        final stack = tester.widget<Stack>(
          find
              .descendant(
                of: find.byType(MaroonTabHeader),
                matching: find.byType(Stack),
              )
              .first,
        );
        expect(stack.clipBehavior, Clip.none);
      },
    );

    testWidgets(
      'tinggi minimal bisa diturunkan; isi yang tinggi tidak terpotong',
      (tester) async {
        await pumpHeader(tester, minHeight: 150);
        expect(tester.getSize(find.byType(MaroonPattern)).height, 150);

        await pumpHeader(
          tester,
          minHeight: 150,
          child: const SizedBox(height: 120, child: Text('tinggi')),
        );
        expect(
          tester.getSize(find.byType(MaroonPattern)).height,
          greaterThan(150),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('judul sebagai heading; isi tampil di bawah judul', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHeader(tester, child: const Text('Total saldo simpanan'));
      expect(
        tester.getSemantics(find.text('Simpanan')),
        containsSemantics(isHeader: true, label: 'Simpanan'),
      );
      expect(
        tester.getTopLeft(find.text('Total saldo simpanan')).dy,
        greaterThan(tester.getBottomLeft(find.text('Simpanan')).dy),
      );
      semantics.dispose();
    });

    testWidgets('tanpa isi: hanya judul, tidak ada jarak ekstra', (
      tester,
    ) async {
      await pumpHeader(tester);
      expect(find.text('Simpanan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SegmentedSwitch', () {
    Widget seg(List<int> changes, {int selected = 0}) => SegmentedSwitch<int>(
      options: const [(0, 'Penarikan'), (1, 'Setoran')],
      selected: selected,
      onChanged: changes.add,
    );

    Material segment(WidgetTester tester, String label) => tester.widget(
      find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first,
    );

    testWidgets('tinggi 50 dan tiap segmen mengisi penuh bingkai (tidak '
        'terpotong di bawah)', (tester) async {
      await _pump(tester, seg([]));
      expect(tester.getSize(find.byType(SegmentedSwitch<int>)).height, 50);
      for (final label in ['Penarikan', 'Setoran']) {
        final box = tester.getSize(
          find
              .ancestor(of: find.text(label), matching: find.byType(Material))
              .first,
        );
        expect(
          box.height,
          48,
          reason: '$label: 50 dikurangi garis 1px atas-bawah',
        );
      }
    });

    testWidgets('segmen aktif marun penuh berteks putih, lainnya putih', (
      tester,
    ) async {
      await _pump(tester, seg([]));
      expect(segment(tester, 'Penarikan').color, AppColors.primary);
      expect(segment(tester, 'Setoran').color, AppColors.surface);
      expect(
        tester.widget<Text>(find.text('Penarikan')).style!.color,
        Colors.white,
      );
    });

    testWidgets(
      'pembaca layar: segmen punya aksi ketuk; ketuk semantik memilih',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final changes = <int>[];
        await _pump(tester, seg(changes));
        expect(
          tester.getSemantics(find.bySemanticsLabel('Setoran')),
          containsSemantics(
            isButton: true,
            hasSelectedState: true,
            isSelected: false,
            hasTapAction: true,
          ),
        );
        tester.semantics.tap(find.semantics.byLabel('Setoran'));
        await tester.pump();
        expect(changes, [1]);
        semantics.dispose();
      },
    );

    testWidgets('ketuk segmen lain memanggil onChanged; segmen aktif tidak', (
      tester,
    ) async {
      final changes = <int>[];
      await _pump(tester, seg(changes));
      await tester.tap(find.text('Penarikan'));
      await tester.tap(find.text('Setoran'));
      expect(changes, [1]);
    });

    testWidgets('layar 320 dengan teks besar tidak overflow', (tester) async {
      await _pump(tester, seg([]), size: const Size(320, 400), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  });

  group('PhotoAttachments', () {
    late RxList<PickedImage> photos;
    late List<ImageSource> added;
    late List<int> removed;

    setUp(() {
      photos = <PickedImage>[].obs;
      added = [];
      removed = [];
    });

    Widget attachments() => PhotoAttachments(
      photos: photos,
      onAdd: added.add,
      onRemove: removed.add,
    );

    testWidgets('kosong: kotak "Tambah foto" dengan penghitung 0/5', (
      tester,
    ) async {
      await _pump(tester, attachments());
      expect(find.text('Tambah foto'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);
    });

    testWidgets('ketuk → pilih galeri atau kamera; tutup sheet tanpa memilih', (
      tester,
    ) async {
      await _pump(tester, attachments());

      await tester.tap(find.text('Tambah foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();
      expect(added, [ImageSource.gallery]);

      await tester.tap(find.text('Tambah foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ambil dengan kamera'));
      await tester.pumpAndSettle();
      expect(added, [ImageSource.gallery, ImageSource.camera]);

      await tester.tap(find.text('Tambah foto'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // ketuk di luar sheet
      await tester.pumpAndSettle();
      expect(added, hasLength(2));
    });

    testWidgets('pembaca layar: "Tambah foto" bisa diaktifkan lewat semantik', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, attachments());
      tester.semantics.tap(find.semantics.byLabel('Tambah foto, 0 dari 5'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih dari galeri'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('pembaca layar: "Hapus foto" bisa diaktifkan lewat semantik', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      photos.addAll([_png('a.png'), _png('b.png')]);
      await _pump(tester, attachments());
      expect(
        tester.getSemantics(find.bySemanticsLabel('Hapus foto b.png')),
        containsSemantics(isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(find.semantics.byLabel('Hapus foto b.png'));
      await tester.pump();
      expect(removed, [1]);
      semantics.dispose();
    });

    testWidgets('pratinjau tampil, hapus memakai indeksnya, penghitung ikut', (
      tester,
    ) async {
      photos.addAll([_png('a.png'), _png('b.png')]);
      await _pump(tester, attachments());
      expect(find.text('2/5'), findsOneWidget);
      expect(find.bySemanticsLabel('Hapus foto b.png'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Hapus foto b.png'));
      expect(removed, [1]);
    });

    testWidgets('batas 5 foto: kotak tambah hilang, ada keterangan', (
      tester,
    ) async {
      photos.addAll([for (var i = 0; i < 5; i++) _png('$i.png')]);
      await _pump(tester, attachments());
      expect(find.text('Tambah foto'), findsNothing);
      expect(find.textContaining('Batas 5 foto tercapai'), findsOneWidget);

      photos.removeAt(0);
      await tester.pump();
      expect(find.text('Tambah foto'), findsOneWidget);
      expect(find.text('4/5'), findsOneWidget);
    });
  });
}
