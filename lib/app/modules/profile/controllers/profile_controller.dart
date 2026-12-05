import 'package:get/get.dart';
import '../../../data/network/api_client.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/image_utils.dart';
import '../../../routes/app_pages.dart';
import '../../../services/auth_service.dart';
import '../../../services/user_service.dart';
import '../../../services/session_service.dart';
import '../models/user_profile.dart';

class ProfileController extends GetxController {
  final AuthService auth;
  final UserService user;
  final SessionService session;

  /// [pickImage] bisa diganti di tes; bawaannya membuka galeri.
  ProfileController({
    required this.auth,
    required this.user,
    required this.session,
    Future<PickedImage?> Function()? pickImage,
  }) : _pickImage = pickImage ?? ImageUtils.pickFromGallery;

  final Future<PickedImage?> Function() _pickImage;

  Rxn<UserProfile> get profile => session.profile;
  RxBool get isLoading => session.isLoading;
  RxnString get error => session.error;

  @override
  void onInit() {
    super.onInit();
    // Selalu segarkan; data lama (jika ada) tetap tampil selama memuat.
    session.load(force: true);
  }

  void reload() => session.load(force: true);

  void goBack() => Get.offAllNamed(AppRoutes.home);

  /// Pilih foto (JPG/PNG ≤ 1 MB) → `PATCH /users/me` (`foto_profil`).
  Future<void> changePhoto() async {
    if (AppUtils.isBusy) return;
    final PickedImage? image;
    try {
      image = await _pickImage();
    } on ImageValidationException catch (e) {
      AppUtils.showWarning('Upload gagal', e.message);
      return;
    }
    if (image == null) return; // dibatalkan

    final updated = await AppUtils.runWithLoading(
      () => user.updateMe(
        files: [
          ApiFile(
            field: 'foto_profil',
            bytes: image!.bytes,
            filename: image.filename,
          ),
        ],
      ),
      message: 'Mengunggah foto...',
      errorTitle: 'Upload gagal',
    );
    if (updated == null) return;

    session.update(updated);
    AppUtils.showSuccess('Foto profil diperbarui');
  }

  void openPersonalData() => Get.toNamed(AppRoutes.personalDetail);
  void openMemberCard() => Get.toNamed(AppRoutes.memberCard);
  void openSecurity() => Get.toNamed(AppRoutes.security);

  /// Sesi lokal selalu dihapus (lihat `AuthService.logout`), jadi pengguna
  /// tidak pernah tertahan di halaman profil walau server tidak terjangkau.
  Future<void> logout() async {
    if (AppUtils.isBusy) return;
    await AppUtils.runWithLoading(() async {
      await auth.logout();
      return true;
    }, message: 'Keluar...');
    session.clear();
    Get.offAllNamed(AppRoutes.login);
  }
}
