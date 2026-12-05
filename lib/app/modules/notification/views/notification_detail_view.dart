import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../models/notification_item.dart';

/// Detail satu notifikasi. Menerima [NotificationItem] lewat `Get.arguments`.
class NotificationDetailView extends StatelessWidget {
  const NotificationDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final item = Get.arguments;
    if (item is! NotificationItem) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: const PageHeader(title: 'Detail Notifikasi'),
        body: Center(
          child: Text(
            'Notifikasi tidak ditemukan',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final isInfo = item.type == NotificationType.info;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PageHeader(
        title: isInfo ? 'Detail Informasi' : 'Detail Transaksi',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isInfo ? AppColors.accentKrem : const Color(0xFFFDF2F2),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Icon(
                isInfo
                    ? Icons.campaign_outlined
                    : Icons.account_balance_wallet_outlined,
                size: 30,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.title,
              style: AppTextStyles.poppinsHeading3.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.schedule,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${item.dateLabel} • ${item.time}',
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.listDivider,
              ),
            ),
            Text(
              item.fullBody ?? item.body,
              style: AppTextStyles.poppinsBody.copyWith(
                height: 1.6,
                color: const Color(0xFF444444),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
