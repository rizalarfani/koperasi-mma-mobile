import 'package:get/get.dart';

import '../../../core/components/slide_confirm_sheet.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/simpanan_service.dart';
import '../models/pengajuan.dart';
import 'pengajuan_saya_controller.dart';

/// Teks aksi pembatalan; artinya bergantung jenis dan status pengajuan.
/// Dipakai kartu "Kelola" di detail dan lembar konfirmasi geser.
class CancelAction {
  const CancelAction({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.consequences,
    required this.keepLabel,
    required this.slideLabel,
    required this.sectionTitle,
    required this.sectionMessage,
    required this.success,
    this.isStop = false,
  });

  /// Tombol di kartu "Kelola", mis. "Hentikan setoran".
  final String label;

  /// Judul lembar konfirmasi, mis. "Hentikan setoran rutin?".
  final String title;

  /// Pengajuan yang dimaksud, mis. "Simpanan Hari Raya · Rp. 100.000 / bulan".
  final String subtitle;

  /// Akibat aksi, satu baris per butir.
  final List<String> consequences;

  /// Tombol aman di lembar konfirmasi.
  final String keepLabel;

  /// Teks pada jalur geser.
  final String slideLabel;

  final String sectionTitle;
  final String sectionMessage;
  final String success;

  /// `true` untuk menghentikan setoran aktif; `false` untuk membatalkan
  /// pengajuan yang menunggu.
  final bool isStop;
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

  /// Pengajuan yang dimaksud pada lembar konfirmasi.
  String _subject(Pengajuan item) =>
      '${item.jenis?.nama ?? item.jenisLabel} · '
      '${AppUtils.formatRupiah(item.nominal)}'
      '${item is PengajuanSetoran ? ' / bulan' : ''}';

  /// `null` bila pengajuan tidak bisa dibatalkan lagi.
  CancelAction? get cancelAction {
    final item = record.value;
    if (item.uuid == null) return null;
    if (item.isWaiting) {
      return CancelAction(
        label: 'Batalkan pengajuan',
        title: 'Batalkan pengajuan?',
        subtitle: _subject(item),
        consequences: item is PengajuanTarik
            ? const [
                'Pengajuan penarikan akan dihapus.',
                'Saldo Anda tidak berubah.',
              ]
            : const ['Pengajuan setoran akan dihapus permanen.'],
        keepLabel: 'Pertahankan pengajuan',
        slideLabel: 'Geser untuk membatalkan',
        sectionTitle: 'Kelola pengajuan',
        sectionMessage:
            'Pengajuan ini masih menunggu persetujuan koperasi. Anda bisa '
            'membatalkannya selama statusnya belum berubah.',
        success: 'Pengajuan dibatalkan',
      );
    }
    // Server menganggap `is_active` kosong sebagai tidak aktif.
    if (item is PengajuanSetoran &&
        item.status == 'Disetujui' &&
        item.isActive == true) {
      return CancelAction(
        label: 'Hentikan setoran',
        title: 'Hentikan setoran rutin?',
        subtitle: _subject(item),
        consequences: const [
          'Setoran bulanan ini akan dinonaktifkan.',
          'Saldo yang sudah terkumpul tidak berubah.',
          'Untuk memulai lagi, ajukan setoran baru.',
        ],
        keepLabel: 'Tetap lanjutkan setoran',
        slideLabel: 'Geser untuk menghentikan',
        sectionTitle: 'Kelola setoran',
        sectionMessage:
            'Anda bisa menghentikan setoran rutin ini kapan saja. Saldo yang '
            'sudah terkumpul tidak berubah.',
        success: 'Setoran rutin dihentikan',
        isStop: true,
      );
    }
    return null;
  }

  Future<void> cancel() async {
    final action = cancelAction;
    final item = record.value;
    final uuid = item.uuid;
    if (action == null || uuid == null || AppUtils.isBusy) return;

    // Aksi sulit dibatalkan → harus lewat geseran penuh, bukan ketukan.
    final confirmed = await SlideConfirmSheet(
      title: action.title,
      subtitle: action.subtitle,
      consequences: action.consequences,
      keepLabel: action.keepLabel,
      slideLabel: action.slideLabel,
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
