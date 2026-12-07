import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/confirm_sheet.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../../../services/simpanan_service.dart';
import '../../pin_entry/controllers/pin_entry_controller.dart';
import '../../pin_entry/models/pin_request.dart';
import '../dto/pengajuan_setoran_dto.dart';
import '../models/jenis_simpanan.dart';
import '../models/pengajuan.dart';
import '../views/setoran_rutin_view.dart' show SetoranConfirmSheet;

/// Form pengajuan setoran rutin bulanan (simpanan Sukarela / Khusus).
class SetoranRutinController extends GetxController with PhotoAttachmentMixin {
  /// [pickImage] bisa diganti di tes; bawaannya membuka kamera/galeri.
  SetoranRutinController({required this.service, PhotoPicker? pickImage})
    : photoPicker = pickImage ?? PhotoAttachmentMixin.defaultPicker;

  final SimpananService service;

  @override
  final PhotoPicker photoPicker;

  final isLoading = true.obs;
  final error = RxnString();
  final options = <JenisSimpanan>[].obs;
  final selected = Rxn<JenisSimpanan>();

  final amountC = TextEditingController();
  final noteC = TextEditingController();
  final amount = RxnInt();
  final amountError = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      final all = await service.getJenisSimpanan();
      options.assignAll(
        all.where(
          (j) => j.isMemberSelectable && j.isActive != false && j.uuid != null,
        ),
      );
      selected.value = options.firstOrNull;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Nominal cepat di bawah kolom setoran per bulan.
  static const presets = [100000, 200000, 500000, 1000000];

  void select(JenisSimpanan jenis) {
    if (options.contains(jenis)) selected.value = jenis;
  }

  void onAmountChanged(String text) {
    amount.value = RupiahInputFormatter.parse(text);
    amountError.value = null;
  }

  bool validateAmount() {
    final value = amount.value;
    amountError.value = value == null || value <= 0
        ? 'Isi nominal setoran per bulan.'
        : null;
    return amountError.value == null && selected.value != null;
  }

  /// "Lanjutkan" di form: buka lembar konfirmasi.
  void review() {
    if (!validateAmount()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    ConfirmSheet.show(SetoranConfirmSheet(controller: this));
  }

  /// "Lanjutkan" di lembar konfirmasi: layar PIN mengirim pengajuan.
  /// Sukses → lembar ditutup, toast, form diganti detail pengajuan.
  Future<void> confirm() async {
    if (!validateAmount()) return;
    final created = await PinEntryController.open(
      PinRequest<PengajuanSetoran>(
        description:
            'Ajukan setoran ${AppUtils.formatRupiah(amount.value)} / bulan',
        loadingMessage: 'Mengirim pengajuan...',
        errorTitle: 'Pengajuan gagal',
        submit: submitWithPin,
      ),
    );
    if (created == null) return; // dibatalkan atau gagal

    Get.until((route) => route is PageRoute); // tutup lembar konfirmasi
    AppUtils.showSuccess('Pengajuan setoran terkirim');
    Get.offNamed(AppRoutes.pengajuanDetail, arguments: created);
  }

  /// Dipanggil layar PIN. Hanya setelah [confirm] memvalidasi isian.
  Future<PengajuanSetoran> submitWithPin(String pin) => service.submitSetoran(
    PengajuanSetoranDto(
      jenisUuid: selected.value!.uuid!,
      nominalPerBulan: amount.value!,
      pin: pin,
      keterangan: noteC.text,
      dokumen: photoFiles(),
    ),
  );

  @override
  void onClose() {
    amountC.dispose();
    noteC.dispose();
    super.onClose();
  }
}
