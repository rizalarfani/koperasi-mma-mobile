import 'package:flutter/material.dart';
import '../../../../core/components/sheet_close_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../models/terms_conditions.dart';

/// Bottom sheet "Syarat dan Ketentuan" (isi bisa di-scroll).
class TermsSheet extends StatelessWidget {
  final TermsConditions terms;
  final VoidCallback onClose;

  const TermsSheet({super.key, required this.terms, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final sections = terms.sections;
    final subtitle = [
      terms.title ?? 'Keanggotaan Koperasi',
      if (terms.version != null) 'Versi ${terms.version}',
    ].join(' • ');

    final height = (MediaQuery.of(context).size.height * 0.66).clamp(
      0.0,
      560.0,
    );

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineForm,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Syarat dan Ketentuan',
                  style: AppTextStyles.poppinsHeading3.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                SheetCloseButton(onPressed: onClose),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, i) {
                final s = sections[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ${s.title}',
                      style: AppTextStyles.poppinsBodyMedium.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.body,
                      style: AppTextStyles.poppinsBody.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
