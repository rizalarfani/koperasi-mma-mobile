import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Indikator kekuatan password: 4 segmen + label di kanan.
///
/// [score] 0–4. Skor 0 menampilkan segmen kosong tanpa label.
///
/// Segmen mengisi sisa lebar baris, jadi tidak pernah meluap di layar sempit.
/// Lebar label dipesan sebesar label terpanjang agar segmen tidak bergeser
/// ketika teks berganti.
class PasswordStrengthBar extends StatelessWidget {
  final int score;

  const PasswordStrengthBar({super.key, required this.score});

  static const _labels = ['', 'Password lemah', 'Password cukup', 'Password kuat', 'Password sangat kuat'];

  Color get _activeColor {
    switch (score) {
      case 1:
        return AppColors.error;
      case 2:
        return AppColors.warning;
      default:
        return AppColors.accentGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.caption;
    Widget text(String value) => Text(
          value,
          style: style,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        );

    return Row(
      children: [
        for (int i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i < score ? _activeColor : AppColors.neutralGrey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
        const SizedBox(width: 12),
        Flexible(
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              // Hanya untuk memesan lebar (tidak tampil, tidak dibaca screen reader).
              for (final l in _labels)
                Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: text(l),
                ),
              text(_labels[score.clamp(0, 4)]),
            ],
          ),
        ),
      ],
    );
  }
}
