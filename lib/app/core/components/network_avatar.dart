import 'package:flutter/material.dart';
import '../../data/network/api_constants.dart';
import '../theme/app_colors.dart';
import 'app_shimmer.dart';

/// Foto bulat dari server. [path] boleh URL bertanda tangan
/// (`foto_profil_url`) atau path relatif. Bila kosong atau gagal dimuat,
/// tampil ikon orang; saat pertama memuat, tampil shimmer.
///
/// Tidak mengirim header `Authorization`: akses berkas sudah diizinkan oleh
/// tanda tangan di URL.
class NetworkAvatar extends StatelessWidget {
  const NetworkAvatar({
    super.key,
    required this.path,
    this.size = 90,
    this.onLoadError,
  });

  final String? path;
  final double size;

  /// Dipanggil setelah frame saat gambar gagal dimuat (mis. URL kedaluwarsa).
  /// Bisa terpanggil lebih dari sekali; penerima yang membatasi pengulangan.
  final VoidCallback? onLoadError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.avatarBackground,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: _image(),
    );
  }

  Widget _image() {
    final p = path;
    if (p == null || p.isEmpty) return _fallback();

    return Image.network(
      ApiConstants.assetUrl(p),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      // Foto lama tetap tampil selagi URL baru dimuat.
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (frame != null || wasSynchronouslyLoaded) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            AppShimmer(child: ShimmerBox(width: size, height: size, radius: 0)),
            child,
          ],
        );
      },
      errorBuilder: (_, _, _) {
        final notify = onLoadError;
        if (notify != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => notify());
        }
        return _fallback();
      },
    );
  }

  Widget _fallback() => Icon(
        Icons.person,
        size: size * 0.55,
        color: AppColors.primaryLight,
      );
}
