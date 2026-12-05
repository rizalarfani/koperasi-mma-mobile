import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Header langkah: tombol kembali, titik progres, dan penanda "1/6".
class StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final VoidCallback onBack;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          Semantics(
            container: true,
            button: true,
            label: 'Kembali',
            child: GestureDetector(
              onTap: onBack,
              behavior: HitTestBehavior.opaque,
              child: const Icon(
                Icons.arrow_back,
                size: 24,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: _Track(currentStep: currentStep, totalSteps: totalSteps),
            ),
          ),
          Text(
            '$currentStep/$totalSteps',
            style: AppTextStyles.caption.copyWith(color: AppColors.textDark),
          ),
        ],
      ),
    );
  }
}

/// Titik-titik langkah yang disambung garis abu-abu di belakangnya.
class _Track extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _Track({required this.currentStep, required this.totalSteps});

  static const double _activeSize = 18;
  static const double _dotSize = 13;
  static const double _gap = 26.5; // jarak antar titik tengah
  static const double _lineHeight = 4;

  @override
  Widget build(BuildContext context) {
    final width = _activeSize / 2 + _gap * (totalSteps - 1) + _dotSize / 2;

    return SizedBox(
      width: width,
      height: _activeSize,
      child: Stack(
        children: [
          // Garis penghubung (abu-abu penuh)
          Positioned(
            left: _activeSize / 2,
            right: _dotSize / 2,
            top: (_activeSize - _lineHeight) / 2,
            height: _lineHeight,
            child: const ColoredBox(color: AppColors.stepInactive),
          ),
          // Garis progres sampai langkah saat ini
          Positioned(
            left: _activeSize / 2,
            width: _gap * (currentStep - 1),
            top: (_activeSize - _lineHeight) / 2,
            height: _lineHeight,
            child: const ColoredBox(color: AppColors.primary),
          ),
          for (int i = 0; i < totalSteps; i++)
            _dot(i, current: i + 1 == currentStep, done: i + 1 <= currentStep),
        ],
      ),
    );
  }

  Widget _dot(int index, {required bool current, required bool done}) {
    final size = current ? _activeSize : _dotSize;
    final centerX = _activeSize / 2 + _gap * index;
    return Positioned(
      left: centerX - size / 2,
      top: (_activeSize - size) / 2,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.primary : AppColors.stepInactive,
        ),
      ),
    );
  }
}
