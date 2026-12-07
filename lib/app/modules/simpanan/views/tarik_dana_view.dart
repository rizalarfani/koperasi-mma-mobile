import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/amount_field.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/choice_card.dart';
import '../../../core/components/confirm_sheet.dart';
import '../../../core/components/detail_section.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/components/status_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/tarik_dana_controller.dart';
import '../utils/sumber_tarik.dart';
import 'simpanan_view.dart' show kategoriIcon;

const _feeNote =
    'Biaya admin dapat disesuaikan koperasi saat pengajuan disetujui.';

/// Form "Tarik Dana". Aturan (biaya, bulan penarikan, rekening) tampil
/// sebelum anggota mengisi, bukan baru sebagai galat.
class TarikDanaView extends GetView<TarikDanaController> {
  const TarikDanaView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Tarik Dana'),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: AppShimmer(child: ShimmerList(itemCount: 3)),
          );
        }
        final error = c.error.value;
        if (error != null) {
          return ErrorRetryView(message: error, onRetry: c.load);
        }
        if (c.accountNumber == null) {
          return const EmptyState(
            icon: Icons.account_balance_outlined,
            title: 'Rekening belum terdaftar',
            message:
                'Penarikan dikirim ke rekening Anda. Hubungi admin koperasi '
                'untuk mendaftarkan nomor rekening.',
          );
        }
        if (c.sources.isEmpty) {
          return const EmptyState(
            icon: Icons.savings_outlined,
            title: 'Belum ada yang bisa ditarik',
            message:
                'Hanya simpanan Sukarela atau Khusus yang bersaldo yang dapat '
                'ditarik. Simpanan Pokok dan Wajib tidak dapat ditarik selama '
                'Anda masih anggota.',
          );
        }
        return _Form(controller: c);
      }),
      bottomNavigationBar: Obx(() {
        final ready =
            !c.isLoading.value &&
            c.error.value == null &&
            c.accountNumber != null &&
            c.sources.isNotEmpty;
        if (!ready) return const SizedBox.shrink();
        return BottomActionBar(
          child: QuickButton(
            text: 'Lanjutkan',
            onPressed: c.canWithdrawNow ? c.review : null,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            borderRadius: 10,
          ),
        );
      }),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.controller});

  final TarikDanaController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text('Sumber simpanan', style: AppTextStyles.label),
        const SizedBox(height: 8),
        Obx(
          () => Column(
            children: [
              for (final (i, s) in c.sources.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                ChoiceCard(
                  icon: kategoriIcon(s.jenis.kategori ?? ''),
                  title: s.jenis.nama ?? s.jenis.label,
                  subtitle: s.jenis.kategori,
                  semanticLabel: s.jenis.label,
                  selected: c.selected.value == s,
                  onTap: () => c.select(s),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Saldo dan aturan bulan ikut pilihan, ditampilkan besar di luar
        // kartu supaya terbaca jelas.
        Obx(() {
          final source = c.selected.value;
          final aturan = c.aturan;
          if (source == null || aturan == null) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo tersedia',
                style: AppTextStyles.poppinsBody.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppUtils.formatRupiah(source.saldo),
                  style: AppTextStyles.poppinsHeading.copyWith(
                    color: AppColors.primary,
                    fontSize: 28,
                    height: 38 / 28,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _AturanPanel(aturan: aturan),
            ],
          );
        }),
        const SizedBox(height: 24),
        Obx(() {
          final max = c.maxAmount;
          return AmountField(
            label: 'Nominal diterima',
            controller: c.amountC,
            onChanged: c.onAmountChanged,
            errorText: c.amountError.value,
            presets: c.quickAmounts,
            maxPreset: (label: 'Semua', value: max),
            helperText: max > 0
                ? 'Maksimal ${AppUtils.formatRupiah(max)} '
                      '(biaya admin ikut dipotong)'
                : 'Saldo belum cukup untuk membayar biaya admin.',
          );
        }),
        const SizedBox(height: 24),
        Obx(
          () => DetailSection(
            title: 'Rincian',
            children: [
              DetailRow(
                label: 'Biaya admin',
                value: AppUtils.formatRupiah(TarikDanaController.fee),
              ),
              const DetailDivider(),
              DetailRow(
                label: 'Dipotong dari saldo',
                value: AppUtils.formatRupiah(c.totalDipotong),
                emphasize: true,
              ),
              const DetailDivider(),
              DetailRow(
                label: 'Perkiraan sisa saldo',
                value: AppUtils.formatRupiah(c.sisaSaldo),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _AccountCard(label: c.accountLabel),
        const SizedBox(height: 12),
        Text(
          _feeNote,
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Aturan bulan penarikan simpanan terpilih: bisa kapan saja atau bulan
/// tertentu, dan apakah bulan ini boleh. Hijau bila boleh, oranye bila belum.
class _AturanPanel extends StatelessWidget {
  const _AturanPanel({required this.aturan});

  final AturanTarik aturan;

  @override
  Widget build(BuildContext context) {
    final tone = aturan.bolehBulanIni ? BadgeTone.success : BadgeTone.warning;
    final bulan = aturan.bulan;
    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              aturan.bolehBulanIni
                  ? Icons.event_available_outlined
                  : Icons.event_busy_outlined,
              size: 22,
              color: tone.foreground,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aturan.judul,
                    style: AppTextStyles.poppinsBodySemiBold.copyWith(
                      color: tone.foreground,
                    ),
                  ),
                  if (bulan != null)
                    Text(
                      bulan,
                      style: AppTextStyles.poppinsBody.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    aturan.status,
                    style: AppTextStyles.poppinsBody.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rekening tujuan, terpisah dari rincian biaya karena ini tempat dana
/// dikirim, bukan angka.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.softSurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.account_balance_outlined,
              size: 22,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekening tujuan',
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(label, style: AppTextStyles.poppinsBodySemiBold),
                Text(
                  'Dikirim ke rekening Anda',
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Konfirmasi penarikan sebelum layar PIN.
class TarikConfirmSheet extends StatelessWidget {
  const TarikConfirmSheet({super.key, required this.controller});

  final TarikDanaController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ConfirmSheet(
      title: 'Konfirmasi penarikan',
      highlight: ('Nominal diterima', AppUtils.formatRupiah(c.amount.value)),
      rows: [
        ('Sumber', c.selected.value?.jenis.label ?? '-'),
        ('Biaya admin', AppUtils.formatRupiah(TarikDanaController.fee)),
        (
          'Perkiraan dipotong dari saldo',
          AppUtils.formatRupiah(c.totalDipotong),
        ),
        ('Rekening tujuan', c.accountLabel),
      ],
      note: _feeNote,
      onContinue: c.confirm,
    );
  }
}
