import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../core/utils/pin_confirm_mixin.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../../routes/app_pages.dart';
import '../../../services/simpanan_service.dart';
import '../dto/pengajuan_setoran_dto.dart';
import '../models/jenis_simpanan.dart';
import '../views/setoran_rutin_view.dart' show SetoranConfirmSheet;

/// Form pengajuan setoran rutin bulanan (simpanan Sukarela / Khusus).
class SetoranRutinController extends GetxController
    with PinConfirmMixin, PhotoAttachmentMixin {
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

  void select(String? label) {
    final match = options.firstWhereOrNull((j) => j.label == label);
    if (match != null) selected.value = match;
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

  void review() {
    if (!validateAmount()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    pinC.clear();
    pinError.value = null;
    PinConfirmSheet.show(SetoranConfirmSheet(controller: this));
  }

  Future<void> submit() async {
    if (!validateAmount() || !validatePin()) return;
    final uuid = selected.value?.uuid;
    final value = amount.value;
    if (uuid == null || value == null) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final dto = PengajuanSetoranDto(
      jenisUuid: uuid,
      nominalPerBulan: value,
      pin: pinC.text,
      keterangan: noteC.text,
      dokumen: photoFiles(),
    );
    final created = await runPinAction(
      () => service.submitSetoran(dto),
      message: 'Mengirim pengajuan...',
      errorTitle: 'Pengajuan gagal',
    );
    if (created == null) return;

    pinC.clear();
    Get.until((route) => route is PageRoute);
    AppUtils.showSuccess('Pengajuan setoran terkirim');
    Get.offNamed(AppRoutes.pengajuanDetail, arguments: created);
  }

  @override
  void onClose() {
    amountC.dispose();
    noteC.dispose();
    super.onClose();
  }
}
