import 'package:get/get.dart';

import '../../../core/utils/paged_list_controller.dart';
import '../../../routes/app_pages.dart';
import '../../../services/simpanan_service.dart';
import '../models/pengajuan.dart';

/// Dua jenis pengajuan simpanan di layar "Pengajuan Saya".
enum JenisPengajuan {
  tarik('Penarikan', ['Menunggu', 'Disetujui', 'Selesai', 'Ditolak']),
  setoran('Setoran', ['Menunggu', 'Disetujui', 'Ditolak']);

  const JenisPengajuan(this.label, this.statuses);
  final String label;

  /// Nilai `status` yang diterima server untuk jenis ini.
  final List<String> statuses;
}

/// Daftar pengajuan anggota, per jenis, bertahap per halaman.
class PengajuanSayaController extends PagedListController<Pengajuan> {
  PengajuanSayaController({
    required this.service,
    JenisPengajuan initial = JenisPengajuan.tarik,
  }) : kind = initial.obs;

  final SimpananService service;

  static const pageSize = 10;

  final Rx<JenisPengajuan> kind;

  /// `null` = semua status.
  final status = RxnString();

  void setKind(JenisPengajuan value) {
    if (value == kind.value) return;
    kind.value = value;
    status.value = null; // daftar status berbeda antar jenis
    load();
  }

  void setStatus(String? value) {
    if (value == status.value) return;
    status.value = value;
    load();
  }

  @override
  Future<PengajuanPage<Pengajuan>> fetchPage(int page) => switch (kind.value) {
    JenisPengajuan.tarik => service.getTarikSaya(
      page: page,
      limit: pageSize,
      status: status.value,
    ),
    JenisPengajuan.setoran => service.getSetoranSaya(
      page: page,
      limit: pageSize,
      status: status.value,
    ),
  };

  /// Membuka detail. Bila dibatalkan di sana, detail yang memuat ulang daftar
  /// ini (termasuk saat detail dibuka lewat form pengajuan).
  Future<void> open(Pengajuan item) async {
    await Get.toNamed(AppRoutes.pengajuanDetail, arguments: item);
  }

  /// Membuka form pengajuan baru, lalu menyegarkan daftar sekembalinya.
  Future<void> create() async {
    await Get.toNamed(switch (kind.value) {
      JenisPengajuan.tarik => AppRoutes.tarikDana,
      JenisPengajuan.setoran => AppRoutes.setoranRutin,
    });
    await load();
  }
}
