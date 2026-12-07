import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/confirm_sheet.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/pembiayaan_service.dart';
import '../../pin_entry/controllers/pin_entry_controller.dart';
import '../../pin_entry/models/pin_request.dart';
import '../dto/pengajuan_pembiayaan_dto.dart';
import '../models/pembiayaan_record.dart';
import '../models/pembiayaan_simulasi.dart';
import '../views/pengajuan_pembiayaan_view.dart' show PembiayaanConfirmSheet;

/// Data barang untuk pengajuan kredit, dari hasil simulasi.
class PengajuanPembiayaanController extends GetxController
    with PhotoAttachmentMixin {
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
    ConfirmSheet.show(PembiayaanConfirmSheet(controller: this));
  }

  /// "Lanjutkan" di lembar konfirmasi: layar PIN mengirim pengajuan.
  /// Galat per kolom dari server → lembar ditutup agar kolomnya terlihat.
  Future<void> confirm() async {
    if (simulation == null || !validateFields()) return;
    final created = await PinEntryController.open(
      PinRequest<PembiayaanRecord>(
        description: 'Ajukan kredit ${merkC.text.trim()} ${tipeC.text.trim()}'
            .trim(),
        loadingMessage: 'Mengirim pengajuan...',
        errorTitle: 'Pengajuan gagal',
        submit: submitWithPin,
      ),
    );
    if (created == null) {
      if (fieldErrors.isNotEmpty) Get.until((route) => route is PageRoute);
      return;
    }
    AppUtils.showSuccess('Pengajuan kredit terkirim');
    // Ke tab Pinjam segmen Kredit Barang: pengajuan baru ada di paling atas.
    Get.offAllNamed(AppRoutes.loanList, arguments: true);
  }

  /// Dipanggil layar PIN. Hanya setelah [confirm] memvalidasi isian.
  Future<PembiayaanRecord> submitWithPin(String pin) async {
    final dto = PengajuanPembiayaanDto(
      simulasi: simulation!.input,
      jenisBarang: jenisC.text,
      merk: merkC.text,
      tipeModel: tipeC.text,
      namaDealer: dealerC.text,
      namaPenjual: sellerC.text,
      pin: pin,
      dokumen: photoFiles(),
    );
    try {
      return await service.submit(dto);
    } on ApiException catch (e) {
      if (e.fieldErrors.isNotEmpty) fieldErrors.assignAll(e.fieldErrors);
      rethrow;
    }
  }

  @override
  void onClose() {
    for (final c in [jenisC, merkC, tipeC, dealerC, sellerC]) {
      c.dispose();
    }
    super.onClose();
  }
}
