import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

/// Pembungkus efek shimmer. Semua placeholder loading memakai ini agar
/// warna & kecepatannya seragam.
///
/// Bungkus **satu kali** untuk seluruh area (mis. satu list), bukan per item,
/// supaya kilau bergerak serempak dan lebih ringan.
class AppShimmer extends StatelessWidget {
  const AppShimmer({
    super.key,
    required this.child,
    this.baseColor = AppColors.shimmerBase,
    this.highlightColor = AppColors.shimmerHighlight,
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: child,
    );
  }
}

/// Kotak placeholder (garis teks, gambar, tombol). [circle] → lingkaran.
/// Harus berada di dalam [AppShimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
    this.circle = false,
  });

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white, // warna di-override oleh shimmer
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Satu baris daftar: ikon bulat + dua baris teks + nominal di kanan
/// (bentuk "Transaksi Terakhir", riwayat, daftar pengajuan).
class ShimmerListItem extends StatelessWidget {
  const ShimmerListItem({super.key, this.hasTrailing = true});

  final bool hasTrailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Row(
        children: [
          const ShimmerBox(height: 36, circle: true),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 140, height: 12),
                SizedBox(height: 8),
                ShimmerBox(width: 80, height: 10),
              ],
            ),
          ),
          if (hasTrailing) const ShimmerBox(width: 64, height: 12),
        ],
      ),
    );
  }
}

/// Daftar placeholder: [itemCount] kartu + shimmer serempak.
/// Pakai di tempat `ListView` data saat `isLoading == true`.
class ShimmerList extends StatelessWidget {
  const ShimmerList({
    super.key,
    this.itemCount = 5,
    this.spacing = 10,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = true,
    this.itemBuilder,
  });

  final int itemCount;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  /// Bentuk item kustom; default [ShimmerListItem].
  final WidgetBuilder? itemBuilder;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        padding: padding,
        shrinkWrap: shrinkWrap,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: spacing),
        itemBuilder: (context, _) =>
            itemBuilder?.call(context) ?? const ShimmerListItem(),
      ),
    );
  }
}

/// Kartu besar (saldo, banner, kartu anggota).
class ShimmerCard extends StatelessWidget {
  const ShimmerCard({super.key, this.height = 140, this.radius = 16});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ShimmerBox(
        width: double.infinity,
        height: height,
        radius: radius,
      ),
    );
  }
}

/// Placeholder satu blok teks: [lines] garis, baris terakhir lebih pendek
/// (nama, alamat, detail data diri).
class ShimmerLines extends StatelessWidget {
  const ShimmerLines({super.key, this.lines = 3, this.height = 12});

  final int lines;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            FractionallySizedBox(
              widthFactor: i == lines - 1 && lines > 1 ? 0.6 : 1,
              child: ShimmerBox(height: height),
            ),
          ],
        ],
      ),
    );
  }
}
