import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/app_shimmer.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_dropdown_field.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/info_alert.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/photo_attachments.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../controllers/setoran_rutin_controller.dart';

/// Form pengajuan "Setoran Rutin".
class SetoranRutinView extends GetView<SetoranRutinController> {
  const SetoranRutinView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Setoran Rutin'),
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
        if (c.options.isEmpty) {
          return const EmptyState(
            icon: Icons.savings_outlined,
            title: 'Belum ada jenis setoran',
            message:
                'Koperasi belum membuka jenis simpanan Sukarela atau Khusus.',
          );
        }
        return _Form(controller: c);
      }),
      bottomNavigationBar: Obx(() {
        final ready =
            !c.isLoading.value && c.error.value == null && c.options.isNotEmpty;
        if (!ready) return const SizedBox.shrink();
        return BottomActionBar(
          child: QuickButton(
            text: 'Lanjutkan',
            onPressed: c.review,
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

  final SetoranRutinController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        const InfoAlert(
          message:
              'Anda mengajukan setoran tetap setiap bulan. Setoran berlaku '
              'setelah disetujui koperasi dan bisa dihentikan kapan saja.',
        ),
        const SizedBox(height: 20),
        CustomDropdownField(
          label: 'Jenis simpanan',
          hint: 'Pilih jenis',
          items: [for (final j in c.options) j.label],
          value: c.selected.value?.label,
          onChanged: c.select,
        ),
        const SizedBox(height: 20),
        Obx(
          () => CustomTextField(
            label: 'Setoran per bulan',
            hint: 'Mis. 200.000',
            controller: c.amountC,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [RupiahInputFormatter()],
            onChanged: c.onAmountChanged,
            errorText: c.amountError.value,
          ),
        ),
        const SizedBox(height: 20),
        CustomTextField(
          label: 'Keterangan (opsional)',
          hint: 'Catatan untuk koperasi',
          controller: c.noteC,
          multilineHeight: 84,
        ),
        const SizedBox(height: 20),
        Text('Foto pendukung (opsional)', style: AppTextStyles.label),
        const SizedBox(height: 4),
        Text(
          'Maksimal 5 foto JPG/PNG, masing-masing 10 MB.',
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        PhotoAttachments(
          photos: c.photos,
          onAdd: c.addPhoto,
          onRemove: c.removePhoto,
        ),
      ],
    );
  }
}

/// Konfirmasi setoran rutin sebelum dikirim.
class SetoranConfirmSheet extends StatelessWidget {
  const SetoranConfirmSheet({super.key, required this.controller});

  final SetoranRutinController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return PinConfirmSheet(
      title: 'Konfirmasi setoran',
      rows: [
        ('Jenis simpanan', c.selected.value?.label ?? '-'),
        ('Setoran per bulan', AppUtils.formatRupiah(c.amount.value)),
        ('Foto pendukung', '${c.photos.length} foto'),
      ],
      pinController: c.pinC,
      pinError: c.pinError,
      onPinChanged: c.onPinChanged,
      openPinSetup: () async => await Get.toNamed(AppRoutes.transactionPin),
      submitLabel: 'Ajukan Setoran',
      onSubmit: c.submit,
    );
  }
}
