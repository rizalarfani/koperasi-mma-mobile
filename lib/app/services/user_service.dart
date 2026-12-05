import '../data/network/api_client.dart';
import '../data/network/api_constants.dart';
import '../modules/member_card/models/member_card.dart';
import '../modules/profile/models/user_profile.dart';

/// Profil dan kartu anggota milik pengguna yang login (`/users/me`, `/users/kartu-anggota`).
class UserService {
  final ApiClient client;

  UserService({required this.client});

  /// `GET /users/me` — profil lengkap anggota yang sedang login.
  Future<UserProfile> getMe() async {
    final res = await client.get(ApiConstants.profile);
    return UserProfile.fromJson(res.dataMap);
  }

  /// `PATCH /users/me` (multipart) — ubah data diri dan/atau unggah foto.
  /// Hanya kirim field yang berubah. Mengembalikan profil terbaru.
  /// Galat validasi: `ApiException.fieldErrors` (mis. `no_handphone`).
  Future<UserProfile> updateMe({
    Map<String, String> fields = const {},
    List<ApiFile> files = const [],
  }) async {
    final res = await client.patchMultipart(
      ApiConstants.profile,
      fields: fields,
      files: files,
    );
    return UserProfile.fromJson(res.dataMap);
  }

  /// `PUT /users/pin` — atur PIN pertama kali, atau ubah dengan [oldPin].
  ///
  /// `GET /users/me` tidak memberi tahu apakah PIN sudah ada, jadi server yang
  /// menentukan: 400 "PIN lama wajib diisi..." atau 401 "PIN lama salah.".
  /// PIN tidak boleh di-log atau disimpan.
  Future<void> setPin(String pin, {String? oldPin}) async {
    await client.put(
      ApiConstants.transactionPin,
      body: {
        'pin': pin,
        if (oldPin != null && oldPin.isNotEmpty) 'old_pin': oldPin,
      },
    );
  }

  /// `GET /users/kartu-anggota` — data kartu anggota digital.
  Future<MemberCard> getKartuAnggota() async {
    final res = await client.get(ApiConstants.memberCard);
    return MemberCard.fromJson(res.dataMap);
  }
}
