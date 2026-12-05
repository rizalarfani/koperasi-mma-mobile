import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Keadaan satu langkah proses. [label] dibacakan pembaca layar.
enum ProcessStepState {
  done('selesai'),
  active('sedang berjalan'),
  pending('belum'),
  failed('ditolak');

  const ProcessStepState(this.label);
  final String label;
}

/// Satu langkah. [date] dan [detail] hanya diisi dengan data yang memang ada
/// di server; jangan menebak tanggal.
class ProcessStep {
  const ProcessStep({
    required this.title,
    required this.state,
    this.date,
    this.detail,
  });

  final String title;
  final ProcessStepState state;
  final String? date;
  final String? detail;
}

/// Garis langkah vertikal: posisi pengajuan sekarang dan apa berikutnya.
/// Keadaan dibedakan lewat bentuk penanda (centang, cincin, silang), tidak
/// hanya warna.
class ProcessTracker extends StatelessWidget {
  const ProcessTracker({super.key, required this.steps});

  final List<ProcessStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepTile(step: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step, required this.isLast});

  final ProcessStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final pending = step.state == ProcessStepState.pending;
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 20,
              child: Column(
                children: [
                  Semantics(
                    label: step.state.label,
                    child: _Marker(state: step.state),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: step.state == ProcessStepState.done
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            step.title,
                            style:
                                (step.state == ProcessStepState.active
                                        ? AppTextStyles.poppinsBodySemiBold
                                        : AppTextStyles.poppinsBodyMedium)
                                    .copyWith(
                                      color: pending
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                    ),
                          ),
                        ),
                        if (step.date != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            step.date!,
                            style: AppTextStyles.poppinsCaption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (step.detail != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        step.detail!,
                        style: AppTextStyles.poppinsCaption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({required this.state});

  final ProcessStepState state;

  @override
  Widget build(BuildContext context) {
    final filled = switch (state) {
      ProcessStepState.done => AppColors.primary,
      ProcessStepState.failed => AppColors.error,
      _ => null,
    };
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ?? AppColors.surface,
        border: filled != null
            ? null
            : Border.all(
                width: 2,
                color: state == ProcessStepState.active
                    ? AppColors.primary
                    : AppColors.inputBorder,
              ),
      ),
      alignment: Alignment.center,
      child: switch (state) {
        ProcessStepState.done => const Icon(
          Icons.check,
          size: 14,
          color: Colors.white,
        ),
        ProcessStepState.failed => const Icon(
          Icons.close,
          size: 14,
          color: Colors.white,
        ),
        ProcessStepState.active => Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
        ),
        ProcessStepState.pending => null,
      },
    );
  }
}
