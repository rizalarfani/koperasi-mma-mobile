import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/empty_state.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/photo_attachments.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../controllers/pengajuan_pembiayaan_controller.dart';

/// "Data Barang": barang yang dikredit, info toko, dan foto pendukung.
class PengajuanPembiayaanView extends GetView<PengajuanPembiayaanController> {
  const PengajuanPembiayaanView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final sim = c.simulation;
    if (sim == null) {
      return const Scaffold(
        appBar: PageHeader(title: 'Data Barang'),
        body: EmptyState(
          icon: Icons.calculate_outlined,
          title: 'Belum ada simulasi',
          message: 'Mulai dari simulasi kredit barang.',
        ),
      );
    }

    Widget field(
      String name,
      String label,
      String hint,
      TextEditingController controller,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Obx(
        () => CustomTextField(
          label: label,
          hint: hint,
          controller: controller,
          textInputAction: TextInputAction.next,
          onChanged: (_) => c.clearError(name),
          errorText: c.fieldErrors[name],
        ),
      ),
    );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        header: true,
        child: Text(text, style: AppTextStyles.poppinsBodySemiBold),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Data Barang'),
      // SingleChildScrollView (bukan ListView) agar kolom di luar layar tidak
      // dibuang dan galatnya tetap terbaca.
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SummaryBox(
              rows: [
                (
                  'Angsuran per bulan',
                  AppUtils.formatRupiah(sim.angsuranPerBulan),
                ),
                ('Tenor', '${sim.input.tenorBulan} bulan'),
                ('Yang dibiayai', AppUtils.formatRupiah(sim.nilaiPembiayaan)),
              ],
            ),
            const SizedBox(height: 24),
            heading('Barang'),
            field('jenis_barang', 'Jenis barang', 'Mis. Laptop', c.jenisC),
            field('merk', 'Merek', 'Mis. Asus', c.merkC),
            field('tipe_model', 'Tipe / model', 'Mis. Vivobook 14', c.tipeC),
            heading('Info toko (opsional)'),
            field(
              'nama_dealer',
              'Nama toko',
              'Nama toko atau rekanan',
              c.dealerC,
            ),
            field('nama_penjual', 'Nama penjual', 'Nama staf toko', c.sellerC),
            Text('Foto pendukung (opsional)', style: AppTextStyles.label),
            const SizedBox(height: 4),
            Text(
              'Mis. brosur atau penawaran harga. Maksimal 5 foto JPG/PNG, '
              'masing-masing 10 MB.',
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
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: QuickButton(
          text: 'Lanjutkan',
          onPressed: c.review,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          borderRadius: 10,
        ),
      ),
    );
  }
}

/// Konfirmasi kredit barang sebelum dikirim.
class PembiayaanConfirmSheet extends StatelessWidget {
  const PembiayaanConfirmSheet({super.key, required this.controller});

  final PengajuanPembiayaanController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final sim = c.simulation!;
    return PinConfirmSheet(
      title: 'Konfirmasi kredit',
      rows: [
        ('Barang', '${c.merkC.text.trim()} ${c.tipeC.text.trim()}'),
        ('Harga barang', AppUtils.formatRupiah(sim.input.hargaBarang)),
        ('Uang muka', AppUtils.formatRupiah(sim.input.uangMuka)),
        ('Tenor', '${sim.input.tenorBulan} bulan'),
        ('Angsuran per bulan', AppUtils.formatRupiah(sim.angsuranPerBulan)),
      ],
      note:
          'Dibayar lewat potong gaji. Biaya lain, bila ada, ditentukan '
          'koperasi saat persetujuan.',
      pinController: c.pinC,
      pinError: c.pinError,
      onPinChanged: c.onPinChanged,
      openPinSetup: () async => await Get.toNamed(AppRoutes.transactionPin),
      submitLabel: 'Ajukan Kredit',
      onSubmit: c.submit,
    );
  }
}
