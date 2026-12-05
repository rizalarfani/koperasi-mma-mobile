import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../models/notification_item.dart';

class NotificationController extends GetxController {
  /// 0 = Transaksi, 1 = Informasi
  final tabIndex = 1.obs;

  // TODO: ganti dengan data dari API
  late final _all = <NotificationItem>[
    const NotificationItem(
      type: NotificationType.info,
      title: 'Pemeliharaan server',
      body:
          'Pemeliharaan server akan dilakukan pada tanggal 28 Oktober 2026 jam 02:00...',
      dateLabel: '28 Okt 2026',
      time: '14:00',
      fullBody:
          'Pemeliharaan server akan dilakukan pada tanggal 28 Oktober 2026 jam 02:00 sampai 04:00 WIB. Selama pemeliharaan, aplikasi tidak dapat diakses. Mohon selesaikan transaksi Anda sebelum waktu tersebut. Terima kasih atas pengertiannya.',
    ),
    const NotificationItem(
      type: NotificationType.info,
      title: 'Tabungan Haji & Umroh',
      body:
          'Sekarang bisa mulai nabung haji & umroh lewat koperasi harkat.....',
      dateLabel: '20 Sept 2026',
      time: '14:00',
    ),
    const NotificationItem(
      type: NotificationType.info,
      title: 'Rapat Anggota Tahunan',
      body:
          'Rapat anggota tahunan (RAT) Koperasi Harkat Negeri akan dilaksanakan pada....',
      dateLabel: '25 Des 2025',
      time: '14:00',
      isUnread: true,
      fullBody:
          'Rapat anggota tahunan (RAT) Koperasi Harkat Negeri akan dilaksanakan pada 25 Desember 2025 pukul 09:00 WIB. Seluruh anggota diharapkan hadir. Informasi lengkap dan agenda rapat akan disampaikan melalui pengumuman berikutnya.',
    ),
    // Data contoh tab Transaksi (desain tab ini belum bisa dibaca dari Figma)
    const NotificationItem(
      type: NotificationType.transaction,
      title: 'Simpanan Sukarela berhasil',
      body: 'Setoran simpanan sukarela sebesar Rp. 200.000 telah diterima.',
      dateLabel: '12 Sep 2026',
      time: '10:15',
      isUnread: true,
    ),
    const NotificationItem(
      type: NotificationType.transaction,
      title: 'Angsuran Pinjaman #3',
      body: 'Pembayaran angsuran pinjaman sebesar Rp. 500.000 berhasil.',
      dateLabel: '20 Okt 2026',
      time: '09:30',
    ),
  ].obs;

  List<NotificationItem> get items {
    return _all.where((e) => e.type == _currentType).toList();
  }

  void selectTab(int index) => tabIndex.value = index;

  int unreadCount(NotificationType type) =>
      _all.where((e) => e.type == type && e.isUnread).length;

  int get unreadInCurrentTab => unreadCount(_currentType);

  NotificationType get _currentType => tabIndex.value == 0
      ? NotificationType.transaction
      : NotificationType.info;

  void markRead(NotificationItem item) {
    final i = _all.indexOf(item);
    if (i < 0 || !item.isUnread) return;
    _all[i] = item.copyWith(isUnread: false);
  }

  /// Buka detail notifikasi dan tandai sudah dibaca.
  void openDetail(NotificationItem item) {
    markRead(item);
    Get.toNamed(AppRoutes.notificationDetail, arguments: item);
  }

  void markAllReadInCurrentTab() {
    for (var i = 0; i < _all.length; i++) {
      if (_all[i].type == _currentType && _all[i].isUnread) {
        _all[i] = _all[i].copyWith(isUnread: false);
      }
    }
  }
}
