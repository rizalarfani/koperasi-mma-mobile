import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/security_controller.dart';

class SecurityView extends GetView<SecurityController> {
  const SecurityView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Keamanan'),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _SecurityItem(
            icon: Icons.pin_outlined,
            title: 'PIN transaksi',
            subtitle: 'Atur atau ubah PIN 6 digit',
            onTap: controller.openTransactionPin,
          ),
          const Divider(height: 1, indent: 20, color: AppColors.listDivider),
          _SecurityItem(
            icon: Icons.lock_outline,
            title: 'Ubah password',
            subtitle: 'Kode verifikasi dikirim ke email Anda',
            onTap: controller.changePassword,
          ),
        ],
      ),
    );
  }
}

class _SecurityItem extends StatelessWidget {
  const _SecurityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 24, color: AppColors.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.poppinsBodySemiBold),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
