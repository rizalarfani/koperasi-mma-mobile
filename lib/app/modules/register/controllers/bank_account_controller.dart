import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/network/api_client.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/image_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/master_service.dart';
import '../../../services/registration_service.dart';
import '../dto/register_kyc_dto.dart';
import '../models/bank.dart';
import '../models/registration_data.dart';
import '../views/widgets/bank_picker_sheet.dart';
import '../utils/registration_guard.dart';

/// Langkah 5 registrasi: `POST /auth/register/kyc` (multipart).
class BankAccountController extends GetxController {
  final RegistrationService registration;
  final MasterService master;

  BankAccountController({required this.registration, required this.master});

  final currentStep = 5;
  final totalSteps = AppConstants.registerTotalSteps;

  final bankController = TextEditingController();
  final accountController = TextEditingController();

  final selectedBank = Rxn<Bank>();
  final ktpBytes = Rxn<Uint8List>();
  final selfieBytes = Rxn<Uint8List>();

  // Nama file asli, dikirim bersama bytes agar server mengenali tipenya.
  String? _ktpFilename;
  String? _selfieFilename;

  /// Pesan validasi server per field (`no_rekening`).
  final fieldErrors = <String, String>{}.obs;

  late final RegistrationData data;

  /// Daftar bank dari `GET /master-bank` (publik, tanpa token).
  final banks = <Bank>[].obs;
  final isLoadingBanks = false.obs;
  final banksError = RxnString();

  final _picker = ImagePicker();

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    data = args is RegistrationData ? args : const RegistrationData();
    loadBanks(); // diambil lebih awal agar daftar siap saat sheet dibuka
  }

  /// Hapus pesan galat satu field saat pengguna mulai mengetik lagi.
  void clearError(String field) {
    if (fieldErrors.containsKey(field)) fieldErrors.remove(field);
  }

  Future<void> loadBanks() async {
    if (isLoadingBanks.value) return;
    isLoadingBanks.value = true;
    banksError.value = null;
    try {
      banks.assignAll(await master.getBanks());
      if (banks.isEmpty) banksError.value = 'Daftar bank belum tersedia.';
    } on ApiException catch (e) {
      banksError.value = e.message;
    } catch (_) {
      banksError.value = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
    } finally {
      isLoadingBanks.value = false;
    }
  }

  void back() => Get.back();

  void openBankPicker() {
    // Pemuatan sebelumnya gagal / kosong → coba lagi saat sheet dibuka.
    if (banks.isEmpty && !isLoadingBanks.value) loadBanks();
    Get.bottomSheet(
      BankPickerSheet(
        banks: banks,
        isLoading: isLoadingBanks,
        error: banksError,
        onRetry: loadBanks,
        onSelected: selectBank,
        onClose: Get.back,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x661E1019),
    );
  }

  void selectBank(Bank bank) {
    selectedBank.value = bank;
    bankController.text = bank.displayName;
    Get.back(); // tutup bottom sheet
  }

  Future<void> pickKtp() async {
    final image = await _pickImage();
    if (image == null) return;
    _ktpFilename = image.filename;
    ktpBytes.value = image.bytes;
  }

  Future<void> pickSelfie() async {
    final image = await _pickImage();
    if (image == null) return;
    _selfieFilename = image.filename;
    selfieBytes.value = image.bytes;
  }

  /// Memilih gambar JPG/JPEG/PNG maksimal 1 MB. Mengembalikan null jika
  /// dibatalkan atau tidak valid (pesan error ditampilkan).
  Future<PickedImage?> _pickImage() async {
    try {
      return await ImageUtils.pickFromGallery(_picker);
    } on ImageValidationException catch (e) {
      AppUtils.showWarning('Upload gagal', e.message);
      return null;
    }
  }

  Future<void> next() async {
    if (!ensureRegistrationSession(data)) return;

    final bankUuid = selectedBank.value?.uuid;
    final account = accountController.text.trim();
    final ktp = ktpBytes.value;
    final selfie = selfieBytes.value;
    if (bankUuid == null) {
      AppUtils.showWarning('Data belum lengkap', 'Pilih nama bank Anda.');
      return;
    }
    if (account.isEmpty) {
      AppUtils.showWarning('Data belum lengkap', 'Nomor rekening wajib diisi.');
      return;
    }
    if (ktp == null || selfie == null) {
      AppUtils.showWarning(
        'Dokumen belum lengkap',
        'Foto KTP dan selfi dengan KTP wajib diunggah.',
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    fieldErrors.clear();
    final saved = await AppUtils.runWithLoading<bool>(
      () async {
        try {
          await registration.setRegistrationKyc(
            RegisterKycDto(
              registrationToken: data.registrationToken,
              bankUuid: bankUuid,
              noRekening: account,
              fotoKtp: ApiFile(
                field: 'foto_ktp',
                bytes: ktp,
                filename: _ktpFilename ?? 'foto_ktp.jpg',
              ),
              fotoSelfie: ApiFile(
                field: 'foto_selfie',
                bytes: selfie,
                filename: _selfieFilename ?? 'foto_selfie.jpg',
              ),
            ),
          );
          return true;
        } on ApiException catch (e) {
          fieldErrors.assignAll(e.fieldErrors); // tampil di bawah kolom terkait
          rethrow;
        }
      },
      message: 'Mengunggah dokumen...',
      errorTitle: 'Gagal menyimpan data',
    );
    if (saved != true) return;

    Get.toNamed(AppRoutes.termsAgreement, arguments: data);
  }

  @override
  void onClose() {
    bankController.dispose();
    accountController.dispose();
    super.onClose();
  }
}
