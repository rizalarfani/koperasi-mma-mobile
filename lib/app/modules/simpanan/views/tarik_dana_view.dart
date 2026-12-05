import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/app_shimmer.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_dropdown_field.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../controllers/tarik_dana_controller.dart';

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
    final muted = AppTextStyles.poppinsCaption.copyWith(
      color: AppColors.textSecondary,
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        CustomDropdownField(
          label: 'Sumber simpanan',
          hint: 'Pilih simpanan',
          items: [for (final s in c.sources) s.jenis.label],
          value: c.selected.value?.jenis.label,
          onChanged: c.select,
        ),
        const SizedBox(height: 8),
        Obx(() {
          final source = c.selected.value;
          if (source == null) return const SizedBox.shrink();
          final rule = source.jenis.withdrawRule;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo ${AppUtils.formatRupiah(source.saldo)}',
                style: AppTextStyles.poppinsBodySemiBold,
              ),
              if (rule != null)
                Text(
                  rule,
                  style: muted.copyWith(
                    color: c.canWithdrawNow
                        ? AppColors.textSecondary
                        : AppColors.warning,
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 20),
        Obx(
          () => CustomTextField(
            label: 'Nominal diterima',
            hint: 'Mis. 500.000',
            controller: c.amountC,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [RupiahInputFormatter()],
            onChanged: c.onAmountChanged,
            errorText: c.amountError.value,
          ),
        ),
        const SizedBox(height: 20),
        Obx(
          () => SummaryBox(
            rows: [
              ('Biaya admin', AppUtils.formatRupiah(TarikDanaController.fee)),
              (
                'Perkiraan dipotong dari saldo',
                AppUtils.formatRupiah(c.totalDipotong),
              ),
              ('Rekening tujuan', c.accountLabel),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(_feeNote, style: muted),
      ],
    );
  }
}

/// Konfirmasi penarikan sebelum dikirim.
class TarikConfirmSheet extends StatelessWidget {
  const TarikConfirmSheet({super.key, required this.controller});

  final TarikDanaController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return PinConfirmSheet(
      title: 'Konfirmasi penarikan',
      rows: [
        ('Sumber', c.selected.value?.jenis.label ?? '-'),
        ('Nominal diterima', AppUtils.formatRupiah(c.amount.value)),
        ('Biaya admin', AppUtils.formatRupiah(TarikDanaController.fee)),
        (
          'Perkiraan dipotong dari saldo',
          AppUtils.formatRupiah(c.totalDipotong),
        ),
        ('Rekening tujuan', c.accountLabel),
      ],
      note: _feeNote,
      pinController: c.pinC,
      pinError: c.pinError,
      onPinChanged: c.onPinChanged,
      openPinSetup: () async => await Get.toNamed(AppRoutes.transactionPin),
      submitLabel: 'Ajukan Penarikan',
      onSubmit: c.submit,
    );
  }
}
