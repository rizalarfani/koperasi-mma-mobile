import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../core/utils/pin_confirm_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/loan_service.dart';
import '../dto/pengajuan_pinjaman_dto.dart';
import '../models/loan_simulation.dart';
import '../views/widgets/loan_apply_sheet.dart';

/// Pengajuan pinjaman dari hasil simulasi: tujuan, foto pendukung, PIN, kirim.
class LoanApplyController extends GetxController
    with PinConfirmMixin, PhotoAttachmentMixin {
  /// [pickImage] bisa diganti di tes; bawaannya membuka kamera/galeri.
  LoanApplyController({
    required this.service,
    this.simulation,
    PhotoPicker? pickImage,
  }) : photoPicker = pickImage ?? PhotoAttachmentMixin.defaultPicker;

  final LoanService service;

  /// Hasil simulasi yang diajukan (dari `Get.arguments` halaman hasil).
  final LoanSimulation? simulation;

  @override
  final PhotoPicker photoPicker;

  final purposeC = TextEditingController();
  final purposeError = RxnString();

  /// Membuka lembar konfirmasi pengajuan.
  void openSheet() {
    if (simulation == null) return;
    PinConfirmSheet.show(LoanApplySheet(controller: this));
  }

  void onPurposeChanged(String _) => purposeError.value = null;

  /// Validasi lokal; `true` bila boleh dikirim. Tidak ada request bila gagal.
  bool _validate() {
    purposeError.value = null;
    var ok = validatePin();
    if (purposeC.text.trim().length > PengajuanPinjamanDto.maxTujuanLength) {
      purposeError.value =
          'Maksimal ${PengajuanPinjamanDto.maxTujuanLength} karakter.';
      ok = false;
    }
    return ok;
  }

  /// Mengirim pengajuan. Berhasil → toast sukses lalu kembali ke Home.
  Future<void> submit() async {
    final sim = simulation;
    final uuid = sim?.product.uuid;
    if (sim == null || uuid == null || !_validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final dto = PengajuanPinjamanDto(
      produkUuid: uuid,
      nominal: sim.principal,
      tenorBulan: sim.tenorMonths,
      pin: pinC.text,
      tujuan: purposeC.text,
      dokumen: photoFiles(),
    );

    final application = await runPinAction(
      () => service.submit(dto),
      message: 'Mengirim pengajuan...',
      errorTitle: 'Pengajuan gagal',
    );
    if (application == null) return;

    pinC.clear(); // PIN tidak disimpan lebih lama dari yang perlu
    if (Get.isBottomSheetOpen ?? false) Get.back(); // tutup lembar konfirmasi
    AppUtils.showSuccess('Pengajuan pinjaman terkirim');
    Get.offAllNamed(AppRoutes.home);
  }

  @override
  void onClose() {
    purposeC.dispose();
    super.onClose();
  }
}
