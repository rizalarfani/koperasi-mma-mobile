import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Konfirmasi aksi yang sulit dibatalkan lewat geseran: pegangan marun harus
/// digeser sampai ujung kanan. Dilepas sebelum [threshold] dari jarak penuh →
/// kembali ke awal dan tidak terjadi apa-apa, jadi tidak bisa tersentuh tanpa
/// sengaja.
///
/// Untuk pembaca layar, kontrol ini berupa tombol biasa: ketuk dua kali
/// langsung mengonfirmasi, jadi pengguna yang tidak bisa menggeser tidak
/// terkunci.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.enabled = true,
  });

  final String label;

  /// Dipanggil sekali saja, ketika geseran mencapai [threshold].
  final VoidCallback onConfirmed;
  final bool enabled;

  /// Porsi jarak geser (0–1) yang dianggap konfirmasi.
  static const threshold = 0.9;

  static const height = 56.0;
  static const _handle = 48.0;
  static const _inset = 4.0;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  // Dibuat di initState (bukan `late` malas): bila pengguna tidak pernah
  // menggeser, controller malas baru terbentuk di dispose() dan memicu galat.
  late final AnimationController _reset;

  double _progress = 0; // 0..1 dari jarak geser
  double _resetFrom = 0;
  bool _confirmed = false;

  bool get _active => widget.enabled && !_confirmed;

  @override
  void initState() {
    super.initState();
    _reset = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(_onReset);
  }

  void _onReset() => setState(() {
    _progress = _resetFrom * (1 - Curves.easeOut.transform(_reset.value));
  });

  @override
  void dispose() {
    _reset.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_active) return;
    setState(() {
      _confirmed = true;
      _progress = 1;
    });
    widget.onConfirmed();
  }

  void _drag(DragUpdateDetails d, double travel) {
    if (!_active || travel <= 0) return;
    _reset.stop();
    setState(() {
      _progress = (_progress + d.delta.dx / travel).clamp(0.0, 1.0);
    });
  }

  void _release() {
    if (!_active) return;
    if (_progress >= SlideToConfirm.threshold) {
      _confirm();
      return;
    }
    _resetFrom = _progress;
    _reset.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        const handle = SlideToConfirm._handle;
        const inset = SlideToConfirm._inset;
        final travel = box.maxWidth - handle - inset * 2;
        return Semantics(
          button: true,
          enabled: _active,
          label: widget.label,
          onTap: _active ? _confirm : null,
          excludeSemantics: true,
          child: Container(
            height: SlideToConfirm.height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.alertBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.only(left: handle + inset * 2),
                    child: Center(
                      // Label memudar saat digeser.
                      child: Opacity(
                        opacity: 1 - _progress,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.label,
                            style: AppTextStyles.poppinsBodyMedium.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: inset + _progress * travel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) => _drag(d, travel),
                    onHorizontalDragEnd: (_) => _release(),
                    onHorizontalDragCancel: _release,
                    child: Container(
                      width: handle,
                      height: handle,
                      decoration: BoxDecoration(
                        color: _active
                            ? AppColors.primary
                            : AppColors.disabledText,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.keyboard_double_arrow_right,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
