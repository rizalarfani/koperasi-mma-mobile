import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/pin_entry_controller.dart';

class PinEntryView extends GetView<PinEntryController> {
  const PinEntryView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  onPressed: () => Get.back<Object?>(),
                  tooltip: 'Batal',
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                ),
              ),
            ),
            // Judul, titik, dan keypad satu blok di tengah layar; bisa
            // digulir bila layar pendek atau teks diperbesar.
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Masukkan PIN Transaksi',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.poppinsHeading3.copyWith(
                              fontSize: 22,
                              height: 30 / 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.request.description,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.poppinsBody.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 32),
                        _PinDots(controller: c),
                        const SizedBox(height: 12),
                        Obx(() {
                          final error = c.error.value;
                          return Column(
                            children: [
                              // Tinggi tetap agar keypad tidak melompat saat
                              // pesan muncul.
                              SizedBox(
                                height: 20,
                                child: Text(
                                  error ?? '',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.label.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                              if (c.pinNotSet)
                                TextButton(
                                  onPressed: c.setupPin,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                  ),
                                  child: const Text('Atur PIN'),
                                ),
                            ],
                          );
                        }),
                        const SizedBox(height: 24),
                        _Keypad(controller: c, keySize: _Keypad.sizeFor(box)),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Titik PIN; bergetar setiap kali PIN ditolak.
class _PinDots extends StatefulWidget {
  const _PinDots({required this.controller});
  final PinEntryController controller;

  @override
  State<_PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<_PinDots>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final Worker _worker;

  @override
  void initState() {
    super.initState();
    _worker = ever(widget.controller.shakes, (_) => _shake.forward(from: 0));
  }

  @override
  void dispose() {
    _worker.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const length = AppConstants.pinLength;
    return AnimatedBuilder(
      animation: _shake,
      builder: (_, child) {
        final t = _shake.value;
        final dx = math.sin(t * math.pi * 6) * 10 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Obx(() {
        final filled = widget.controller.filled.value;
        return Semantics(
          label: '$filled dari $length digit PIN terisi',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < length; i++)
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < filled ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: i < filled
                          ? AppColors.primary
                          : AppColors.inputBorder,
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

/// Keypad 3×4 di tengah. Ukuran tombol mengikuti layar: sebesar mungkin
/// sampai [maxKey], mengecil sampai [minKey] di layar pendek.
class _Keypad extends StatelessWidget {
  const _Keypad({required this.controller, required this.keySize});
  final PinEntryController controller;
  final double keySize;

  static const minKey = 64.0;
  static const maxKey = 88.0;
  static const gapX = 24.0;
  static const gapY = 16.0;

  /// Perkiraan tinggi judul, titik, dan pesan di atas keypad.
  static const _headerHeight = 200.0;

  /// Ukuran tombol untuk area [box] (sudah dikurangi tombol Batal).
  static double sizeFor(BoxConstraints box) {
    final byWidth = (box.maxWidth - 48 - 2 * gapX) / 3; // 48 = padding sisi
    final byHeight = (box.maxHeight - _headerHeight - 3 * gapY) / 4;
    return math.min(byWidth, byHeight).clamp(minKey, maxKey);
  }

  @override
  Widget build(BuildContext context) {
    Widget digit(int d) => _Key(
      label: '$d',
      size: keySize,
      filled: true,
      onTap: () => controller.addDigit(d),
      child: Text(
        '$d',
        style: AppTextStyles.poppinsHeading.copyWith(
          fontSize: keySize * 0.36,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );

    Widget row(List<Widget> keys, {bool last = false}) => Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : gapY),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, k) in keys.indexed) ...[
            if (i > 0) const SizedBox(width: gapX),
            k,
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          row([for (final d in r) digit(d)]),
        row(last: true, [
          SizedBox(width: keySize, height: keySize),
          digit(0),
          _Key(
            label: 'Hapus digit',
            size: keySize,
            onTap: controller.removeDigit,
            child: Icon(
              Icons.backspace_outlined,
              size: keySize * 0.32,
              color: AppColors.textPrimary,
            ),
          ),
        ]),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.size,
    required this.onTap,
    required this.child,
    this.filled = false,
  });

  final String label;
  final double size;
  final VoidCallback onTap;
  final Widget child;

  /// Tombol angka berlatar tipis; tombol hapus tanpa latar.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      // Isi disembunyikan dari pembaca layar, jadi aksi ketuk InkWell ikut
      // hilang: pasang di sini.
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: filled ? AppColors.softSurface : Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
