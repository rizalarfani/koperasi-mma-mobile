import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/user_service.dart';
import '../../../services/session_service.dart';
import '../../profile/models/user_profile.dart';

class EditPersonalController extends GetxController {
  final UserService service;
  final SessionService session;

  EditPersonalController({required this.service, required this.session});

  // Nama & email hanya ditampilkan (API tidak mengizinkan mengubah email;
  // nama dikunci oleh desain).
  final nameC = TextEditingController();
  final emailC = TextEditingController();

  // Yang bisa diubah.
  final phoneC = TextEditingController();
  final addressC = TextEditingController();
  final departmentC = TextEditingController();
  final birthPlaceC = TextEditingController();
  final birthDateC = TextEditingController(); // teks tampil saja
  final religionC = TextEditingController();
  final postalCodeC = TextEditingController();
  final positionC = TextEditingController();

  final birthDate = Rxn<DateTime>();

  /// Server hanya menerima nilai di [genders], jadi tidak bisa dikosongkan.
  final gender = RxnString();
  static const genders = ['Laki-laki', 'Perempuan'];

  static final earliestBirthDate = DateTime(1940);

  /// Pesan validasi server per field (nama field API sebagai kunci).
  final fieldErrors = <String, String>{}.obs;

  UserProfile? _original;

  @override
  void onInit() {
    super.onInit();
    final p = session.profile.value;
    if (p != null) {
      _fill(p);
    } else {
      // Profil belum ada (mis. gagal dimuat): muat, lalu isi kolom.
      session.load().then((_) {
        final loaded = session.profile.value;
        if (loaded != null) _fill(loaded);
      });
    }
  }

  void _fill(UserProfile p) {
    _original = p;
    nameC.text = p.namaLengkap ?? '';
    emailC.text = p.email ?? '';
    phoneC.text = p.noHandphone ?? '';
    addressC.text = p.alamat ?? '';
    departmentC.text = p.departemen ?? '';
    birthPlaceC.text = p.tempatLahir ?? '';
    religionC.text = p.agama ?? '';
    postalCodeC.text = p.kodePos ?? '';
    positionC.text = p.jabatan ?? '';
    gender.value = genders.contains(p.jenisKelamin) ? p.jenisKelamin : null;
    _setBirthDate(DateTime.tryParse(p.tanggalLahir ?? ''));
  }

  void _setBirthDate(DateTime? value) {
    birthDate.value = value;
    birthDateC.text = value == null ? '' : AppUtils.formatDate(value);
  }

  void setBirthDate(DateTime value) {
    _setBirthDate(value);
    clearError('tanggal_lahir');
  }

  void setGender(String? value) {
    gender.value = value;
    clearError('jenis_kelamin');
  }

  /// `1990-05-07`, format yang diterima server.
  static String isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Hapus pesan galat satu field saat pengguna mulai mengetik lagi.
  void clearError(String field) {
    if (fieldErrors.containsKey(field)) fieldErrors.remove(field);
  }

  /// Hanya field yang berubah dari data awal.
  Map<String, String> get changedFields {
    final o = _original;
    final result = <String, String>{};
    void diff(String key, String now, String? before) {
      final value = now.trim();
      if (value != (before ?? '')) result[key] = value;
    }

    diff('no_handphone', phoneC.text, o?.noHandphone);
    diff('alamat', addressC.text, o?.alamat);
    diff('departemen', departmentC.text, o?.departemen);
    diff('tempat_lahir', birthPlaceC.text, o?.tempatLahir);
    diff('agama', religionC.text, o?.agama);
    diff('kode_pos', postalCodeC.text, o?.kodePos);
    diff('jabatan', positionC.text, o?.jabatan);

    final date = birthDate.value;
    final originalDate = DateTime.tryParse(o?.tanggalLahir ?? '');
    if (date != null &&
        (originalDate == null || isoDate(date) != isoDate(originalDate))) {
      result['tanggal_lahir'] = isoDate(date);
    }
    final selected = gender.value;
    if (selected != null && selected != o?.jenisKelamin) {
      result['jenis_kelamin'] = selected;
    }
    return result;
  }

  Future<void> save() async {
    if (_original == null) {
      AppUtils.showWarning('Belum bisa menyimpan', 'Data diri belum dimuat.');
      return;
    }
    final fields = changedFields;
    if (fields.isEmpty) {
      Get.back(); // tidak ada perubahan
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    fieldErrors.clear();
    final updated = await AppUtils.runWithLoading<UserProfile>(
      () async {
        try {
          return await service.updateMe(fields: fields);
        } on ApiException catch (e) {
          fieldErrors.assignAll(e.fieldErrors); // tampil di bawah kolom terkait
          rethrow;
        }
      },
      message: 'Menyimpan data...',
      errorTitle: 'Gagal menyimpan',
    );
    if (updated == null) return;

    session.update(updated);
    AppUtils.showSuccess('Data berhasil disimpan');
    Get.back();
  }

  @override
  void onClose() {
    nameC.dispose();
    emailC.dispose();
    phoneC.dispose();
    addressC.dispose();
    departmentC.dispose();
    birthPlaceC.dispose();
    birthDateC.dispose();
    religionC.dispose();
    postalCodeC.dispose();
    positionC.dispose();
    super.onClose();
  }
}
