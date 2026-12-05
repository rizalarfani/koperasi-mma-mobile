import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/registration_service.dart';
import '../dto/register_profile_dto.dart';
import '../models/registration_data.dart';
import '../utils/registration_guard.dart';

enum Gender { male, female }

/// Langkah 4 registrasi: `POST /auth/register/profile`.
class CompleteProfileController extends GetxController {
  final RegistrationService service;

  CompleteProfileController({required this.service});

  final currentStep = 4;
  final totalSteps = AppConstants.registerTotalSteps;

  final nameController = TextEditingController();
  final nikController = TextEditingController();
  final addressController = TextEditingController();

  final gender = Gender.male.obs;
  final department = RxnString();

  /// Pesan validasi server per field (`nik`, `alamat`).
  final fieldErrors = <String, String>{}.obs;

  // TODO: Replace with departments loaded from the API
  final departments = const [
    'Teknik Informatika',
    'Manajemen',
    'Akuntansi',
    'Hukum',
    'Keperawatan',
  ];

  late final RegistrationData data;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    data = args is RegistrationData ? args : const RegistrationData();
    nameController.text = data.name;
  }

  void selectGender(Gender value) => gender.value = value;

  void selectDepartment(String? value) => department.value = value;

  /// Hapus pesan galat satu field saat pengguna mulai mengetik lagi.
  void clearError(String field) {
    if (fieldErrors.containsKey(field)) fieldErrors.remove(field);
  }

  /// Nilai yang diterima server: `Laki-laki` atau `Perempuan`.
  String get jenisKelamin =>
      gender.value == Gender.male ? 'Laki-laki' : 'Perempuan';

  void back() => Get.back();

  Future<void> next() async {
    if (!ensureRegistrationSession(data)) return;

    final nik = nikController.text.trim();
    final address = addressController.text.trim();
    final dept = department.value;
    if (!RegExp(r'^\d{16}$').hasMatch(nik)) {
      AppUtils.showWarning('NIK tidak valid', 'NIK harus 16 digit angka.');
      return;
    }
    if (dept == null || dept.isEmpty) {
      AppUtils.showWarning('Data belum lengkap', 'Pilih departemen Anda.');
      return;
    }
    if (address.isEmpty) {
      AppUtils.showWarning('Data belum lengkap', 'Alamat lengkap wajib diisi.');
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    fieldErrors.clear();
    final saved = await AppUtils.runWithLoading<bool>(
      () async {
        try {
          await service.setRegistrationProfile(
            RegisterProfileDto(
              registrationToken: data.registrationToken,
              namaLengkap: data.name,
              nik: nik,
              jenisKelamin: jenisKelamin,
              departemen: dept,
              alamat: address,
            ),
          );
          return true;
        } on ApiException catch (e) {
          fieldErrors.assignAll(e.fieldErrors); // tampil di bawah kolom terkait
          rethrow;
        }
      },
      message: 'Menyimpan data...',
      errorTitle: 'Gagal menyimpan data',
    );
    if (saved != true) return;

    Get.toNamed(AppRoutes.bankAccount, arguments: data);
  }

  @override
  void onClose() {
    nameController.dispose();
    nikController.dispose();
    addressController.dispose();
    super.onClose();
  }
}
