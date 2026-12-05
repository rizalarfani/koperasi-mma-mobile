import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/member_card_controller.dart';
import '../models/member_card.dart';
import 'widgets/member_card_face.dart';

class MemberCardView extends GetView<MemberCardController> {
  const MemberCardView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PageHeader(title: 'Kartu Anggota'),
      body: Obx(() {
        final card = c.card.value;
        if (card == null) {
          return c.isLoading.value
              ? const _CardSkeleton()
              : ErrorRetryView(
                  message: c.error.value ?? 'Gagal memuat kartu anggota.',
                  onRetry: c.load,
                );
        }
        return _Content(
          card: card,
          cardKey: c.cardKey,
          onDownload: c.downloadCard,
        );
      }),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.card,
    required this.cardKey,
    required this.onDownload,
  });
  final MemberCard card;
  final GlobalKey cardKey;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final statusColor = card.isActive ? AppColors.success : AppColors.warning;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RepaintBoundary(
            key: cardKey,
            child: MemberCardFace(card: card),
          ),
          const SizedBox(height: 28),
          Text(
            'Informasi Kepesertaan',
            style: AppTextStyles.poppinsBody.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            label: 'Status Kepesertaan',
            value: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  card.isActive
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 16,
                  color: statusColor,
                ),
                const SizedBox(width: 4),
                Text(
                  AppUtils.orDash(card.statusKeanggotaan),
                  style: AppTextStyles.poppinsCaption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.listDivider),
          _InfoRow(
            label: 'Tanggal Bergabung',
            value: Text(
              AppUtils.formatDate(card.tanggalBergabung),
              style: AppTextStyles.poppinsCaption.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download_outlined, size: 20),
              label: Text(
                'Unduh Kartu Anggota',
                style: AppTextStyles.poppinsBodyLarge.copyWith(
                  color: AppColors.primary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          value,
        ],
      ),
    );
  }
}

/// Placeholder shimmer: kartu + judul + dua baris informasi.
class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: const AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: double.infinity, height: 170, radius: 12),
            SizedBox(height: 28),
            ShimmerBox(width: 150, height: 14),
            SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 120, height: 12),
                ShimmerBox(width: 70, height: 12),
              ],
            ),
            SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 120, height: 12),
                ShimmerBox(width: 90, height: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
