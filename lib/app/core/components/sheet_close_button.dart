import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tombol tutup lembar bawah: lingkaran kecil dengan area sentuh 48dp.
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Tutup',
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          color: AppColors.softSurface,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.close, size: 18, color: AppColors.primary),
      ),
    );
  }
}
