import 'package:flutter/material.dart';
import '../../../../core/components/sheet_close_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/app_utils.dart';
import '../../models/saldo_simpanan.dart';

/// Bottom sheet "Rincian Simpanan": total saldo dalam kartu marun dengan
/// hitung-naik, bar komposisi per jenis simpanan, lalu daftar rincian.
class SaldoDetailSheet extends StatelessWidget {
  const SaldoDetailSheet({
    super.key,
    required this.summary,
    required this.onClose,
  });

  final SaldoSummary summary;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final rows = summary.rows;
    final total = summary.total;
    final updated = summary.lastUpdated;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rincian Simpanan',
                          style: AppTextStyles.poppinsHeading3.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Saldo Anda per jenis simpanan',
                          style: AppTextStyles.poppinsBody.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SheetCloseButton(onPressed: onClose),
                ],
              ),
              const SizedBox(height: 18),
              _TotalHero(
                total: total,
                jenisAktif: rows.where((r) => r.saldo > 0).length,
              ),
              const SizedBox(height: 22),
              _CompositionBar(rows: rows, total: total),
              const SizedBox(height: 22),
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _KategoriTile(row: rows[i], total: total),
              ],
              if (summary.isEmpty) ...[
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Belum ada saldo simpanan.',
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
              if (updated != null) ...[
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Diperbarui ${AppUtils.formatDate(updated)}',
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Warna & ikon tiap jenis simpanan (jenis lain dari server memakai abu-abu).
({Color color, IconData icon, String? note}) _style(String kategori) =>
    switch (kategori) {
      'Pokok' => (
        color: AppColors.primary,
        icon: Icons.savings_outlined,
        note: 'Sekali saat bergabung',
      ),
      'Wajib' => (
        color: AppColors.accentGold,
        icon: Icons.event_repeat_outlined,
        note: 'Rutin setiap bulan',
      ),
      'Sukarela' => (
        color: AppColors.accentRose,
        icon: Icons.volunteer_activism_outlined,
        note: 'Sesuai keinginan Anda',
      ),
      _ => (
        color: AppColors.textSecondary,
        icon: Icons.account_balance_wallet_outlined,
        note: null,
      ),
    };

class _TotalHero extends StatelessWidget {
  const _TotalHero({required this.total, required this.jenisAktif});

  final double total;
  final int jenisAktif;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.primary, // marun polos
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: Colors.white70,
              ),
              const SizedBox(width: 6),
              Text(
                'Total saldo simpanan',
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: total),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppUtils.formatRupiah(value),
                style: AppTextStyles.poppinsHeading.copyWith(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
          ),
          if (jenisAktif > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$jenisAktif jenis simpanan aktif',
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bar komposisi: satu garis bersegmen, lebar tiap segmen = porsi saldo.
class _CompositionBar extends StatelessWidget {
  const _CompositionBar({required this.rows, required this.total});

  final List<SaldoRow> rows;
  final double total;

  @override
  Widget build(BuildContext context) {
    final segments = [
      for (final r in rows)
        if (r.saldo > 0) r,
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 12,
        color: AppColors.listDivider,
        alignment: Alignment.centerLeft,
        child: total <= 0 || segments.isEmpty
            ? null
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, t, child) => FractionallySizedBox(
                  widthFactor: t.clamp(0.001, 1.0),
                  child: child,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < segments.length; i++)
                      Expanded(
                        flex: (segments[i].saldo / total * 1000).round().clamp(
                          1,
                          1000,
                        ),
                        child: Container(
                          margin: EdgeInsets.only(
                            right: i == segments.length - 1 ? 0 : 2,
                          ),
                          color: _style(segments[i].kategori).color,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _KategoriTile extends StatelessWidget {
  const _KategoriTile({required this.row, required this.total});

  final SaldoRow row;
  final double total;

  @override
  Widget build(BuildContext context) {
    final style = _style(row.kategori);
    final percent = total > 0 ? row.saldo / total * 100 : 0.0;
    final percentLabel = percent <= 0
        ? null
        : percent < 1
        ? '<1%'
        : '${percent.round()}%';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: style.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(style.icon, size: 22, color: style.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.kategori, style: AppTextStyles.poppinsBodyMedium),
                if (style.note != null)
                  Text(
                    style.note!,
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
              Text(
                AppUtils.formatRupiah(row.saldo),
                style: AppTextStyles.poppinsBodyMedium.copyWith(
                  color: row.saldo > 0
                      ? AppColors.textDark
                      : AppColors.disabledText,
                ),
              ),
              if (percentLabel != null)
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    percentLabel,
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: style.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
