import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Pilihan antar dua-tiga tampilan dalam satu layar, selebar layar:
/// berbingkai marun, segmen aktif marun penuh, sudut 8, tinggi [height].
///
/// Sengaja tidak memakai `SegmentedButton` bawaan: tinggi segmennya mengikuti
/// tinggi intrinsik teks (±40), sehingga isian segmen tidak memenuhi bingkai
/// bila kontrol dibuat lebih tinggi.
class SegmentedSwitch<T> extends StatelessWidget {
  const SegmentedSwitch({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  /// Pasangan nilai–label.
  final List<(T, String)> options;
  final T selected;

  /// Dipanggil hanya bila memilih segmen yang belum aktif.
  final ValueChanged<T> onChanged;

  static const height = 50.0;
  static const _radius = 8.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: AppColors.primary),
      ),
      child: ClipRRect(
        // Sudut dalam = sudut luar dikurangi tebal garis.
        borderRadius: BorderRadius.circular(_radius - 1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, (value, label)) in options.indexed) ...[
              if (i > 0)
                const VerticalDivider(width: 1, color: AppColors.primary),
              Expanded(
                child: _Segment(
                  label: label,
                  selected: value == selected,
                  onTap: () {
                    if (value != selected) onChanged(value);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      // Isi disembunyikan dari pembaca layar, jadi aksi ketuk InkWell ikut
      // hilang: pasang di sini.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.poppinsBodyMedium.copyWith(
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
