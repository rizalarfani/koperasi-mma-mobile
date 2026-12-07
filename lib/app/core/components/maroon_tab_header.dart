import 'package:flutter/material.dart';

import '../theme/text_styles.dart';
import 'maroon_pattern.dart';

/// Kepala tab bottom nav (Simpan, Pinjam): latar marun berornamen tanpa
/// lengkung, judul, dan isi opsional di bawahnya.
///
/// Kartu aksi ditaruh tepat di bawah header (tata letak biasa, tanpa
/// `Transform`), sedangkan latar marun menjulur [overlap] px ke bawah, ke
/// belakang kartu, sehingga kartu tampak menjorok seperti kartu saldo di Home.
/// Dengan begitu seluruh kartu ada di dalam kotak layoutnya sendiri dan bisa
/// diketuk; kartu yang hanya digeser ke atas dengan `Transform` kehilangan
/// ketukan di bagian yang keluar dari kotaknya (ikon ada di sana).
class MaroonTabHeader extends StatelessWidget {
  const MaroonTabHeader({
    super.key,
    required this.title,
    this.child,
    this.minHeight = defaultMinHeight,
  });

  /// Tinggi minimal header Home dan tab Simpan.
  static const defaultMinHeight = 192.0;

  /// Bagian latar marun yang menjulur ke belakang kartu aksi di bawahnya.
  static const overlap = 50.0;

  final String title;

  /// Isi di bawah judul (mis. total saldo).
  final Widget? child;

  /// Tinggi latar marun yang tampak, termasuk status bar dan [overlap]. Kotak
  /// layout header sendiri lebih rendah sebesar [overlap].
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final topPad = top > 0 ? top : 24.0;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight - overlap),
      child: Stack(
        // Latar menjulur ke bawah kotak header, di belakang kartu aksi.
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: -overlap,
            child: MaroonPattern(
              // Ornamen kecil di kanan baris judul; titik di atas kartu aksi.
              painter: MaroonPatternPainter(
                plane: Offset(-60, topPad + 22),
                triangle: Offset(-108, topPad + 12),
                dashes: Offset(-152, topPad + 30),
                dot: const Offset(-28, -(overlap + 10)),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topPad + 8, 20, 8),
            child: Column(
              // Min: tinggi mengikuti isi, bukan memenuhi parent yang berbatas.
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTextStyles.poppinsHeading3.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                if (child != null) ...[const SizedBox(height: 6), child!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
