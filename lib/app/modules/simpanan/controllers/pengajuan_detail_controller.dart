import 'package:get/get.dart';

import '../../../core/components/confirm_dialog.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/simpanan_service.dart';
import '../models/pengajuan.dart';
import 'pengajuan_saya_controller.dart';

/// Teks aksi pembatalan; artinya bergantung jenis dan status pengajuan.
class CancelAction {
  const CancelAction({
    required this.label,
    required this.title,
    required this.message,
    required this.success,
  });

  final String label;
  final String title;
  final String message;
  final String success;
}

/// Detail satu pengajuan simpanan. Data dari daftar tampil dulu, lalu
/// disegarkan dari server.
class PengajuanDetailController extends GetxController {
  PengajuanDetailController({required this.service, required Pengajuan initial})
    : record = Rx<Pengajuan>(initial);

  final SimpananService service;
  final Rx<Pengajuan> record;

  final isLoading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final uuid = record.value.uuid;
    if (uuid == null) return;
    isLoading.value = true;
    error.value = null;
    try {
      record.value = await switch (record.value) {
        PengajuanTarik() => service.getTarikDetail(uuid),
        PengajuanSetoran() => service.getSetoranDetail(uuid),
      };
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      isLoading.value = false;
    }
  }

  /// `null` bila pengajuan tidak bisa dibatalkan lagi.
  CancelAction? get cancelAction {
    final item = record.value;
    if (item.uuid == null) return null;
    if (item.isWaiting) {
      return CancelAction(
        label: 'Batalkan pengajuan',
        title: 'Batalkan pengajuan?',
        message: item is PengajuanTarik
            ? 'Pengajuan penarikan akan dihapus. Saldo Anda tidak berubah.'
            : 'Pengajuan setoran akan dihapus permanen.',
        success: 'Pengajuan dibatalkan',
      );
    }
    // Server menganggap `is_active` kosong sebagai tidak aktif.
    if (item is PengajuanSetoran &&
        item.status == 'Disetujui' &&
        item.isActive == true) {
      return const CancelAction(
        label: 'Hentikan setoran',
        title: 'Hentikan setoran rutin?',
        message:
            'Setoran bulanan ini akan dinonaktifkan. Saldo yang sudah '
            'terkumpul tidak berubah. Untuk memulai lagi, ajukan setoran baru.',
        success: 'Setoran rutin dihentikan',
      );
    }
    return null;
  }

  Future<void> cancel() async {
    final action = cancelAction;
    final item = record.value;
    final uuid = item.uuid;
    if (action == null || uuid == null || AppUtils.isBusy) return;

    final confirmed = await ConfirmDialog(
      title: action.title,
      message: action.message,
      confirmLabel: action.label,
    ).show();
    if (!confirmed) return;

    final done = await AppUtils.runWithLoading<bool>(() async {
      switch (item) {
        case PengajuanTarik():
          await service.batalkanTarik(uuid);
        case PengajuanSetoran():
          await service.batalkanSetoran(uuid);
      }
      return true;
    }, message: 'Memproses...');
    if (done != true) {
      // Status mungkin sudah berubah (mis. baru disetujui koperasi).
      await load();
      return;
    }

    // Daftar di bawah halaman ini (bila ada) sudah basi.
    if (Get.isRegistered<PengajuanSayaController>()) {
      Get.find<PengajuanSayaController>().load();
    }
    Get.back(result: true);
    AppUtils.showSuccess(action.success);
  }
}
