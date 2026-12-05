import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Warna lencana. Status selalu disertai ikon dan teks, tidak hanya warna.
enum BadgeTone {
  success(Color(0xFFE8F5E9), AppColors.success, Icons.check_circle_outline),
  warning(Color(0xFFFFF3E0), AppColors.warning, Icons.schedule),
  error(Color(0xFFFDECEA), AppColors.error, Icons.cancel_outlined),
  info(Color(0xFFE3F2FD), AppColors.info, Icons.autorenew),
  neutral(AppColors.listDivider, AppColors.textSecondary, Icons.help_outline);

  const BadgeTone(this.background, this.foreground, this.icon);
  final Color background;
  final Color foreground;
  final IconData icon;

  /// Status teks bebas dari server → warna. Dikenali: berhasil/lunas/disetujui
  /// /selesai (hijau), menunggu/belum bayar (oranye), diproses (biru), gagal/ditolak/
  /// dibatalkan (merah); selain itu netral.
  static BadgeTone fromStatus(String? status) {
    final s = status?.trim().toLowerCase();
    if (s == null || s.isEmpty) return neutral;
    // Urutan penting: "Menunggu Persetujuan" dan "Belum Lunas" memuat kata
    // yang juga dipakai status sukses, jadi status tertunda dicek lebih dulu.
    if (s.contains('gagal') || s.contains('tolak') || s.contains('batal')) {
      return error;
    }
    if (s.contains('menunggu') ||
        s.contains('belum') ||
        s.contains('pending')) {
      return warning;
    }
    if (s.contains('proses')) return info;
    if (s.contains('berhasil') ||
        s.contains('lunas') ||
        s.contains('setuju') ||
        s.contains('selesai')) {
      return success;
    }
    return neutral;
  }
}

/// Status ringan: titik berwarna + teks berwarna, tanpa latar/pil. Status
/// tetap terbaca lewat teks (tidak hanya warna). [onDark] untuk latar gelap
/// (teks putih, titik putih).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.onDark = false,
  });

  /// Dari teks status server.
  factory StatusBadge.fromStatus(String? status, {Key? key}) => StatusBadge(
    key: key,
    label: (status == null || status.trim().isEmpty)
        ? 'Tidak diketahui'
        : status,
    tone: BadgeTone.fromStatus(status),
  );

  final String label;
  final BadgeTone tone;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : tone.foreground;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
