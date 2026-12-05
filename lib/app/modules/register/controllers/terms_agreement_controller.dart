import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:signature/signature.dart';
import '../../../data/network/api_client.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/master_service.dart';
import '../../../services/registration_service.dart';
import '../dto/register_complete_dto.dart';
import '../models/registered_user.dart';
import '../models/registration_data.dart';
import '../models/terms_conditions.dart';
import '../views/widgets/terms_sheet.dart';
import '../utils/registration_guard.dart';

/// Langkah 6 registrasi: `POST /auth/register/complete` (multipart).
class TermsAgreementController extends GetxController {
  final RegistrationService registration;
  final MasterService master;

  TermsAgreementController({required this.registration, required this.master});

  final currentStep = 6;
  final totalSteps = AppConstants.registerTotalSteps;

  final agreed = false.obs;
  final hasSignature = false.obs;

  final signatureController = SignatureController(
    penStrokeWidth: 2,
    penColor: const Color(0xFF1A1014),
  );

  /// Syarat & ketentuan aktif dari `GET /terms-conditions/active` (publik).
  final terms = Rxn<TermsConditions>();
  final isLoadingTerms = true.obs;

  /// Pesan bila gagal memuat atau belum ada syarat aktif (`null` = tidak ada masalah).
  final termsError = RxnString();

  late final RegistrationData data;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    data = args is RegistrationData ? args : const RegistrationData();
    signatureController.addListener(_syncSignature);
    loadTerms();
  }

  Future<void> loadTerms() async {
    isLoadingTerms.value = true;
    termsError.value = null;
    try {
      final result = await master.getActiveTerms();
      terms.value = result;
      if (result == null) {
        termsError.value = 'Syarat dan ketentuan belum tersedia.';
      }
    } on ApiException catch (e) {
      termsError.value = e.message;
    } catch (_) {
      termsError.value = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
    } finally {
      isLoadingTerms.value = false;
    }
  }

  void _syncSignature() => hasSignature.value = signatureController.isNotEmpty;

  void back() => Get.back();

  /// Persetujuan hanya bisa diberikan setelah syarat & ketentuan berhasil
  /// dimuat (pengguna tidak boleh menyetujui teks yang belum bisa dibaca).
  void toggleAgreed(bool value) {
    if (terms.value == null) {
      AppUtils.showWarning(
        'Belum bisa menyetujui',
        termsError.value ?? 'Syarat dan ketentuan sedang dimuat.',
      );
      if (!isLoadingTerms.value) loadTerms();
      return;
    }
    agreed.value = value;
  }

  void clearSignature() {
    signatureController.clear();
    hasSignature.value = false;
  }

  void openTerms() {
    final current = terms.value;
    if (current == null) {
      if (!isLoadingTerms.value) loadTerms();
      return;
    }
    Get.bottomSheet(
      TermsSheet(terms: current, onClose: Get.back),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x661E1019),
    );
  }

  /// Tombol kirim aktif hanya jika syarat & ketentuan sudah dicentang.
  bool get canSubmit => agreed.value && terms.value != null;

  Future<void> submit() async {
    if (!canSubmit) return;
    if (!ensureRegistrationSession(data)) return;

    final termsUuid = terms.value?.uuid;
    if (termsUuid == null) {
      AppUtils.showWarning(
        'Syarat dan ketentuan tidak valid',
        'Muat ulang syarat dan ketentuan, lalu coba lagi.',
      );
      loadTerms();
      return;
    }

    // Server mewajibkan tanda tangan berformat PNG.
    final Uint8List? signaturePng = signatureController.isEmpty
        ? null
        : await signatureController.toPngBytes();
    if (signaturePng == null || signaturePng.isEmpty) {
      AppUtils.showWarning(
        'Tanda tangan belum diisi',
        'Silakan tanda tangani pada kotak yang tersedia.',
      );
      return;
    }

    final RegisteredUser? user = await AppUtils.runWithLoading<RegisteredUser>(
      () => registration.completeRegistration(
        RegisterCompleteDto(
          registrationToken: data.registrationToken,
          termsUuid: termsUuid,
          tandaTangan: ApiFile(
            field: 'tanda_tangan',
            bytes: signaturePng,
            filename: 'tanda_tangan.png',
          ),
        ),
      ),
      message: 'Mengirim pendaftaran...',
      errorTitle: 'Pendaftaran gagal',
    );
    if (user == null) return;

    // Akun dibuat berstatus "Menunggu Verifikasi": kembali ke login.
    Get.offAllNamed(AppRoutes.login);
    AppUtils.showSuccess(
      'Akun Anda menunggu verifikasi admin.',
      title: 'Pendaftaran berhasil',
      duration: const Duration(seconds: 5),
    );
  }

  @override
  void onClose() {
    signatureController.dispose();
    super.onClose();
  }
}
