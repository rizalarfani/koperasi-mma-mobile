import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/confirm_sheet.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/photo_attachment_mixin.dart';
import '../../../routes/app_pages.dart';
import '../../../services/loan_service.dart';
import '../../pin_entry/controllers/pin_entry_controller.dart';
import '../../pin_entry/models/pin_request.dart';
import '../dto/pengajuan_pinjaman_dto.dart';
import '../models/loan_application.dart';
import '../models/loan_simulation.dart';
import '../views/widgets/loan_apply_sheet.dart';

/// Pengajuan pinjaman dari hasil simulasi: tujuan, foto pendukung, lalu
/// layar PIN yang mengirimnya.
class LoanApplyController extends GetxController with PhotoAttachmentMixin {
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
    ConfirmSheet.show(LoanApplySheet(controller: this));
  }

  void onPurposeChanged(String _) => purposeError.value = null;

  /// Validasi lokal; `true` bila boleh dikirim. Tidak ada request bila gagal.
  bool _validate() {
    purposeError.value = null;
    if (purposeC.text.trim().length > PengajuanPinjamanDto.maxTujuanLength) {
      purposeError.value =
          'Maksimal ${PengajuanPinjamanDto.maxTujuanLength} karakter.';
      return false;
    }
    return true;
  }

  /// "Lanjutkan" di lembar konfirmasi: validasi tujuan, lalu layar PIN
  /// mengirim pengajuan. Sukses → toast lalu kembali ke Home.
  Future<void> confirm() async {
    final sim = simulation;
    if (sim == null || sim.product.uuid == null || !_validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final application = await PinEntryController.open(
      PinRequest<LoanApplication>(
        description: 'Ajukan pinjaman ${AppUtils.formatRupiah(sim.principal)}',
        loadingMessage: 'Mengirim pengajuan...',
        errorTitle: 'Pengajuan gagal',
        submit: submitWithPin,
      ),
    );
    if (application == null) return; // dibatalkan atau gagal

    if (Get.isBottomSheetOpen ?? false) Get.back(); // tutup lembar konfirmasi
    AppUtils.showSuccess('Pengajuan pinjaman terkirim');
    Get.offAllNamed(AppRoutes.home);
  }

  /// Dipanggil layar PIN. Hanya setelah [confirm] memvalidasi isian.
  Future<LoanApplication> submitWithPin(String pin) {
    final sim = simulation!;
    return service.submit(
      PengajuanPinjamanDto(
        produkUuid: sim.product.uuid!,
        nominal: sim.principal,
        tenorBulan: sim.tenorMonths,
        pin: pin,
        tujuan: purposeC.text,
        dokumen: photoFiles(),
      ),
    );
  }

  @override
  void onClose() {
    purposeC.dispose();
    super.onClose();
  }
}
