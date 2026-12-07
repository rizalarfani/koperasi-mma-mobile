import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/amount_field.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/choice_card.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/info_alert.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/photo_attachments.dart';
import '../../../core/components/confirm_sheet.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/setoran_rutin_controller.dart';
import 'simpanan_view.dart' show kategoriIcon;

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
        const SizedBox(height: 24),
        Text('Jenis simpanan', style: AppTextStyles.label),
        const SizedBox(height: 8),
        Obx(
          () => Column(
            children: [
              for (final (i, j) in c.options.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                ChoiceCard(
                  icon: kategoriIcon(j.kategori ?? ''),
                  title: j.nama ?? j.label,
                  subtitle: j.kategori,
                  semanticLabel: j.label,
                  selected: c.selected.value == j,
                  onTap: () => c.select(j),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Obx(
          () => AmountField(
            label: 'Setoran per bulan',
            controller: c.amountC,
            onChanged: c.onAmountChanged,
            errorText: c.amountError.value,
            presets: SetoranRutinController.presets,
          ),
        ),
        const SizedBox(height: 24),
        CustomTextField(
          label: 'Keterangan (opsional)',
          hint: 'Catatan untuk koperasi',
          controller: c.noteC,
          multilineHeight: 84,
        ),
        const SizedBox(height: 24),
        Text('Foto pendukung (opsional)', style: AppTextStyles.label),
        const SizedBox(height: 8),
        PhotoAttachments(
          photos: c.photos,
          onAdd: c.addPhoto,
          onRemove: c.removePhoto,
        ),
      ],
    );
  }
}

/// Konfirmasi setoran rutin sebelum layar PIN.
class SetoranConfirmSheet extends StatelessWidget {
  const SetoranConfirmSheet({super.key, required this.controller});

  final SetoranRutinController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final jenis = c.selected.value;
    final note = c.noteC.text.trim();
    final photos = c.photos.length;
    return ConfirmSheet(
      title: 'Konfirmasi setoran',
      highlight: ('Setoran per bulan', AppUtils.formatRupiah(c.amount.value)),
      rows: [
        ('Jenis simpanan', jenis?.nama ?? jenis?.label ?? '-'),
        if (jenis?.kategori case final kategori?) ('Kategori', kategori),
        if (note.isNotEmpty) ('Keterangan', note),
        if (photos > 0) ('Foto pendukung', '$photos foto'),
      ],
      note: 'Mulai berlaku setelah disetujui koperasi.',
      onContinue: c.confirm,
    );
  }
}
