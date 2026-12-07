import 'package:flutter/material.dart';
import '../../../../core/components/app_shimmer.dart';
import '../../../../core/components/error_retry_view.dart';
import '../../../../core/components/segmented_switch.dart';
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
    final next = r.nextInstallment;
    return Container(
      // Memotong sorotan baris pertama/terakhir mengikuti sudut kartu.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Column(
        children: [
          for (final (i, a) in r.angsuran.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.listDivider),
            _InstallmentRow(
              item: a,
              overdue: a.isOverdue(now),
              isNext: identical(a, next),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dua tampilan di bawah hero: "Ringkasan" (rincian) dan "Jadwal" (angsuran).
/// Jadwal yang panjang tidak lagi menumpuk di dasar halaman; pilihan tab
/// hanya keadaan tampilan, jadi disimpan di sini.
class LoanDetailTabs extends StatefulWidget {
  const LoanDetailTabs({
    super.key,
    required this.summary,
    required this.schedule,
  });

  /// Isi tab Ringkasan (bagian-bagian rincian beserta jaraknya).
  final List<Widget> summary;

  /// Isi tab Jadwal.
  final Widget schedule;

  @override
  State<LoanDetailTabs> createState() => _LoanDetailTabsState();
}

enum _DetailTab { ringkasan, jadwal }

class _LoanDetailTabsState extends State<LoanDetailTabs> {
  var _tab = _DetailTab.ringkasan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedSwitch<_DetailTab>(
          options: const [
            (_DetailTab.ringkasan, 'Ringkasan'),
            (_DetailTab.jadwal, 'Jadwal'),
          ],
          selected: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        const SizedBox(height: 16),
        if (_tab == _DetailTab.ringkasan)
          ...widget.summary
        else
          widget.schedule,
      ],
    );
  }
}

enum _RowState { paid, overdue, next, upcoming }

/// Satu angsuran: penanda status, nomor dan tanggal, nominal. Diketuk untuk
/// melihat rincian pokok dan bunga. Baris angsuran berikutnya diberi latar.
class _InstallmentRow extends StatefulWidget {
  const _InstallmentRow({
    required this.item,
    required this.overdue,
    required this.isNext,
  });

  final LoanInstallment item;
  final bool overdue;
  final bool isNext;

  @override
  State<_InstallmentRow> createState() => _InstallmentRowState();
}

class _InstallmentRowState extends State<_InstallmentRow> {
  var _expanded = false;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final state = item.isPaid
        ? _RowState.paid
        : widget.overdue
        ? _RowState.overdue
        : widget.isNext
        ? _RowState.next
        : _RowState.upcoming;
    final (badge, badgeColor) = switch (state) {
      _RowState.paid => ('Lunas', AppColors.success),
      _RowState.overdue => ('Terlambat', AppColors.error),
      _RowState.next => ('Berikutnya', AppColors.primary),
      _RowState.upcoming => (null, AppColors.textSecondary),
    };
    final date = item.isPaid && item.tanggalBayar != null
        ? 'Dibayar ${AppUtils.formatDate(item.tanggalBayar)}'
        : 'Jatuh tempo ${AppUtils.formatDate(item.tanggalJatuhTempo)}';
    final title = 'Angsuran ke-${item.bulanKe ?? '-'}';
    final amount = AppUtils.formatRupiah(item.totalAngsuran);
    final breakdown =
        'Pokok ${AppUtils.formatRupiah(item.nominalPokok)} · '
        'Bunga ${AppUtils.formatRupiah(item.nominalBunga)}';
    final status = item.isPaid
        ? 'lunas'
        : widget.overdue
        ? 'terlambat'
        : 'belum bayar';

    return Semantics(
      button: true,
      expanded: _expanded,
      label:
          '$title, ${date.toLowerCase()}, $amount, $status'
          '${_expanded ? ', ${breakdown.toLowerCase()}' : ''}',
      // Isi disembunyikan dari pembaca layar, jadi aksi ketuk InkWell ikut
      // hilang: pasang di sini.
      onTap: _toggle,
      excludeSemantics: true,
      child: Material(
        color: widget.isNext ? AppColors.alertBackground : Colors.transparent,
        child: InkWell(
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Marker(state: state),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppTextStyles.poppinsBodyMedium),
                          Text(
                            date,
                            style: AppTextStyles.poppinsCaption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(amount, style: AppTextStyles.poppinsBodySemiBold),
                        if (badge != null)
                          Text(
                            badge,
                            style: AppTextStyles.poppinsCaption.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                if (_expanded)
                  Padding(
                    padding: const EdgeInsets.only(left: 34, top: 8),
                    child: Text(
                      breakdown,
                      style: AppTextStyles.poppinsCaption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lingkaran 22 px: lunas = marun penuh bercentang, terlambat = merah,
/// berikutnya = marun bertitik, belum tiba = kosong.
class _Marker extends StatelessWidget {
  const _Marker({required this.state});
  final _RowState state;

  @override
  Widget build(BuildContext context) {
    final Widget? inner = switch (state) {
      _RowState.paid => const Icon(Icons.check, size: 14, color: Colors.white),
      _RowState.overdue => const Icon(
        Icons.priority_high,
        size: 14,
        color: AppColors.error,
      ),
      _RowState.next => Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
      ),
      _RowState.upcoming => null,
    };
    final color = switch (state) {
      _RowState.overdue => AppColors.error,
      _RowState.upcoming => AppColors.inputBorder,
      _ => AppColors.primary,
    };
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == _RowState.paid ? AppColors.primary : Colors.white,
        border: Border.all(
          color: color,
          width: state == _RowState.upcoming ? 1.5 : 2,
        ),
      ),
      child: inner,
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
