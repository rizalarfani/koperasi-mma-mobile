import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../../../services/session_service.dart';
import '../../profile/models/user_profile.dart';

class PersonalDetailController extends GetxController {
  final SessionService session;

  PersonalDetailController({required this.session});

  Rxn<UserProfile> get profile => session.profile;
  RxBool get isLoading => session.isLoading;
  RxnString get error => session.error;

  @override
  void onInit() {
    super.onInit();
    // Profil biasanya sudah dimuat oleh halaman Profil; hanya ambil bila kosong.
    session.load();
  }

  void retry() => session.load(force: true);

  void editData() => Get.toNamed(AppRoutes.editPersonal);
}
