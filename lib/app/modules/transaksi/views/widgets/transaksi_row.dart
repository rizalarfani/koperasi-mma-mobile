import 'package:flutter/material.dart';
import '../../../../core/components/status_badge.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/app_utils.dart';
import '../../models/transaksi_item.dart';

/// Ikon, warna latar, dan warna nominal per jenis transaksi.
extension TransaksiKindStyle on TransaksiKind {
  IconData get icon => switch (this) {
    TransaksiKind.setor => Icons.south_west_rounded,
    TransaksiKind.tarik => Icons.north_east_rounded,
    TransaksiKind.angsuran => Icons.receipt_long_outlined,
  };

  Color get tint => switch (this) {
    TransaksiKind.setor => AppColors.success,
    TransaksiKind.tarik => AppColors.error,
    TransaksiKind.angsuran => AppColors.primary,
  };

  Color get tintBackground => switch (this) {
    TransaksiKind.setor => const Color(0xFFE8F5E9),
    TransaksiKind.tarik => const Color(0xFFFDECEA),
    TransaksiKind.angsuran => AppColors.alertBackground,
  };
}

/// Satu baris transaksi yang bisa diketuk (tinggi ≥ 64dp).
class TransaksiRow extends StatelessWidget {
  const TransaksiRow({super.key, required this.item, required this.onTap});

  final TransaksiItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final amount = item.nominal == null
        ? '-'
        : '${item.sign} ${AppUtils.formatRupiah(item.nominal)}';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.listDivider),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.kind.tintBackground,
                ),
                child: Icon(item.kind.icon, size: 20, color: item.kind.tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.poppinsBodySemiBold,
                    ),
                    Text(
                      '${AppUtils.formatDate(item.date)} · ${item.subtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.poppinsCaption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amount,
                        style: AppTextStyles.poppinsBodySemiBold.copyWith(
                          color: item.isSuccess
                              ? item.kind.tint
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (!item.isSuccess) ...[
                      const SizedBox(height: 4),
                      StatusBadge.fromStatus(item.status),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
