import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Tampilan gagal-memuat dengan tombol "Coba Lagi". Dipakai di tempat konten
/// yang gagal diambil dari API (bukan untuk aksi simpan, yang memakai toast).
class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({
    super.key,
    required this.message,
    required this.onRetry,
    this.compact = false,
  });

  final String message;
  final VoidCallback onRetry;

  /// Versi ringkas untuk dipakai di dalam satu bagian halaman (bukan satu layar penuh).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 16)
            : const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined,
                size: compact ? 28 : 48, color: AppColors.textSecondary),
            SizedBox(height: compact ? 8 : 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.poppinsBody
                  .copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: compact ? 10 : 20),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 20),
              label: const Text('Coba Lagi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
