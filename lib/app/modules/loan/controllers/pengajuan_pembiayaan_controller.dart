import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../core/utils/pin_confirm_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/pembiayaan_service.dart';
import '../dto/pengajuan_pembiayaan_dto.dart';
import '../models/pembiayaan_simulasi.dart';
import '../views/pengajuan_pembiayaan_view.dart' show PembiayaanConfirmSheet;

/// Data barang untuk pengajuan kredit, dari hasil simulasi.
class PengajuanPembiayaanController extends GetxController
    with PinConfirmMixin, PhotoAttachmentMixin {
  /// [pickImage] bisa diganti di tes; bawaannya membuka kamera/galeri.
  PengajuanPembiayaanController({
    required this.service,
    this.simulation,
    PhotoPicker? pickImage,
  }) : photoPicker = pickImage ?? PhotoAttachmentMixin.defaultPicker;

  final PembiayaanService service;
  final SimulasiPembiayaan? simulation;

  @override
  final PhotoPicker photoPicker;

  final jenisC = TextEditingController();
  final merkC = TextEditingController();
  final tipeC = TextEditingController();
  final dealerC = TextEditingController();
  final sellerC = TextEditingController();

  /// Galat per kolom, dengan nama field API sebagai kunci.
  final fieldErrors = <String, String>{}.obs;

  Map<String, TextEditingController> get _required => {
    'jenis_barang': jenisC,
    'merk': merkC,
    'tipe_model': tipeC,
  };

  Map<String, TextEditingController> get _optional => {
    'nama_dealer': dealerC,
    'nama_penjual': sellerC,
  };

  void clearError(String field) => fieldErrors.remove(field);

  /// Validasi lokal; `true` bila boleh dikirim.
  bool validateFields() {
    const max = PengajuanPembiayaanDto.maxTextLength;
    final errors = <String, String>{};
    for (final e in _required.entries) {
      if (e.value.text.trim().isEmpty) errors[e.key] = 'Wajib diisi.';
    }
    for (final e in {..._required, ..._optional}.entries) {
      if (e.value.text.trim().length > max) {
        errors[e.key] = 'Maksimal $max karakter.';
      }
    }
    fieldErrors.assignAll(errors);
    return errors.isEmpty;
  }

  void review() {
    if (simulation == null || !validateFields()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    pinC.clear();
    pinError.value = null;
    PinConfirmSheet.show(PembiayaanConfirmSheet(controller: this));
  }

  Future<void> submit() async {
    final sim = simulation;
    if (sim == null || !validateFields() || !validatePin()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final dto = PengajuanPembiayaanDto(
      simulasi: sim.input,
      jenisBarang: jenisC.text,
      merk: merkC.text,
      tipeModel: tipeC.text,
      namaDealer: dealerC.text,
      namaPenjual: sellerC.text,
      pin: pinC.text,
      dokumen: photoFiles(),
    );
    final created = await runPinAction(
      () async {
        try {
          return await service.submit(dto);
        } on ApiException catch (e) {
          if (e.fieldErrors.isNotEmpty) fieldErrors.assignAll(e.fieldErrors);
          rethrow;
        }
      },
      message: 'Mengirim pengajuan...',
      errorTitle: 'Pengajuan gagal',
    );
    if (created == null) return;

    pinC.clear();
    AppUtils.showSuccess('Pengajuan kredit terkirim');
    // Ke tab Pinjam segmen Kredit Barang: pengajuan baru ada di paling atas.
    Get.offAllNamed(AppRoutes.loanList, arguments: true);
  }

  @override
  void onClose() {
    for (final c in [jenisC, merkC, tipeC, dealerC, sellerC]) {
      c.dispose();
    }
    super.onClose();
  }
}
