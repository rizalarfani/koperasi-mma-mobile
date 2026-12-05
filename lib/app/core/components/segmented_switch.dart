import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pilihan antar dua-tiga tampilan dalam satu layar, selebar layar.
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
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        segments: [
          for (final (value, label) in options)
            ButtonSegment<T>(
              value: value,
              label: Text(label, textAlign: TextAlign.center),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
        style: SegmentedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: AppColors.surface,
          selectedBackgroundColor: AppColors.primary,
          selectedForegroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.inputBorder),
        ),
      ),
    );
  }
}
