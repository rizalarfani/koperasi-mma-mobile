import 'package:flutter/material.dart';
import '../../../../core/components/app_shimmer.dart';
import '../../../../core/components/error_retry_view.dart';
import '../../../../core/components/status_badge.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/app_utils.dart';
import '../../models/loan_record.dart';
import '../loan_list_view.dart' show loanTone;

class LoanHero extends StatelessWidget {
  const LoanHero({super.key, required this.record, this.title});
  final LoanRecord record;

  /// Pengganti nama produk (mis. nama barang pada kredit barang).
  final String? title;

  @override
  Widget build(BuildContext context) {
    final status = record.status;
    final next = record.nextInstallment;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title ?? record.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.poppinsBody.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: StatusBadge(
                  onDark: true,
                  label: status == LoanStatus.lainnya
                      ? (record.statusPengajuan ?? status.label)
                      : status.badgeLabel,
                  tone: loanTone(status),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppUtils.formatRupiah(record.nominalPinjaman),
              style: AppTextStyles.poppinsHeading.copyWith(
                color: Colors.white,
                fontSize: 30,
                height: 40 / 30,
              ),
            ),
          ),
          Text(
            'Diajukan ${AppUtils.formatDate(record.submittedAt)}',
            style: AppTextStyles.poppinsCaption.copyWith(color: Colors.white70),
          ),
          if (record.angsuran.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: record.progress,
                minHeight: 6,
                backgroundColor: Colors.white24,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${record.paidCount} dari ${record.angsuran.length} angsuran lunas',
              style: AppTextStyles.poppinsCaption.copyWith(
                color: Colors.white70,
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 16),
              const Divider(height: 1, color: Colors.white24),
              const SizedBox(height: 16),
              _NextInstallment(item: next),
            ],
          ],
        ],
      ),
    );
  }
}

class LoanDocumentRow extends StatelessWidget {
  const LoanDocumentRow({super.key, required this.doc});
  final LoanDocument doc;

  @override
  Widget build(BuildContext context) {
    final isPdf = (doc.mimetype ?? '').contains('pdf');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppUtils.orDash(doc.namaFile),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.poppinsBodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            doc.sizeLabel,
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Jadwal angsuran: data, sedang memuat, gagal, atau belum tersedia.
class InstallmentSchedule extends StatelessWidget {
  const InstallmentSchedule({
    super.key,
    required this.record,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final LoanRecord record;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = record;
    if (r.angsuran.isEmpty) {
      if (isLoading) {
        return const AppShimmer(child: ShimmerList(itemCount: 3));
      }
      final message = error;
      if (message != null) {
        return ErrorRetryView(
          compact: true,
          message: message,
          onRetry: onRetry,
        );
      }
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.alertBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          r.status.hasSchedule
              ? 'Jadwal angsuran belum tersedia.'
              : 'Jadwal angsuran tersedia setelah pinjaman disetujui.',
          style: AppTextStyles.poppinsBody,
        ),
      );
    }
    final now = DateTime.now();
    return Column(
      children: [
        for (final a in r.angsuran) ...[
          _InstallmentTile(item: a, overdue: a.isOverdue(now)),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _InstallmentTile extends StatelessWidget {
  const _InstallmentTile({required this.item, required this.overdue});
  final LoanInstallment item;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final StatusBadge badge = item.isPaid
        ? const StatusBadge(label: 'Lunas', tone: BadgeTone.success)
        : overdue
        ? const StatusBadge(label: 'Terlambat', tone: BadgeTone.error)
        : const StatusBadge(label: 'Belum bayar', tone: BadgeTone.warning);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: overdue ? AppColors.error : AppColors.listDivider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Angsuran ke-${item.bulanKe ?? '-'}',
                  style: AppTextStyles.poppinsBodySemiBold,
                ),
              ),
              badge,
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  item.isPaid && item.tanggalBayar != null
                      ? 'Dibayar ${AppUtils.formatDate(item.tanggalBayar)}'
                      : 'Jatuh tempo ${AppUtils.formatDate(item.tanggalJatuhTempo)}',
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                AppUtils.formatRupiah(item.totalAngsuran),
                style: AppTextStyles.poppinsBodySemiBold,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pokok ${AppUtils.formatRupiah(item.nominalPokok)} · Bunga ${AppUtils.formatRupiah(item.nominalBunga)}',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tagihan berikutnya langsung di atas hero marun: label kecil, nominal
/// besar, dan keterangan jatuh tempo (hitung mundur atau keterlambatan).
class _NextInstallment extends StatelessWidget {
  const _NextInstallment({required this.item});
  final LoanInstallment item;

  @override
  Widget build(BuildContext context) {
    final days = item.daysUntilDue(DateTime.now());
    final overdue = days != null && days < 0;
    final hint = switch (days) {
      null => null,
      < 0 => 'Terlambat ${-days} hari',
      0 => 'Jatuh tempo hari ini',
      _ => '$days hari lagi',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Angsuran berikutnya',
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: Colors.white70,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppUtils.formatRupiah(item.totalAngsuran),
                  style: AppTextStyles.poppinsHeading3.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppUtils.formatDate(item.tanggalJatuhTempo),
                  style: AppTextStyles.poppinsBodySemiBold.copyWith(
                    color: Colors.white,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint,
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: overdue ? AppColors.onDarkWarning : Colors.white70,
                      fontWeight: overdue ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
