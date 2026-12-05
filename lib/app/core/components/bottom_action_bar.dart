import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Bilah aksi yang menempel di bawah layar (untuk `Scaffold.bottomNavigationBar`):
/// latar putih, garis tipis di atas, dan menghormati area gestur sistem.
///
/// Dengan begitu tombol utama selalu terjangkau ibu jari tanpa menggulir form.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.listDivider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: child,
        ),
      ),
    );
  }
}
