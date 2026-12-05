enum NotificationType { transaction, info }

class NotificationItem {
  final NotificationType type;
  final String title;
  final String body;
  final String dateLabel;
  final String time;
  final bool isUnread;

  /// Isi lengkap untuk halaman detail; bila null memakai [body].
  final String? fullBody;

  const NotificationItem({
    required this.type,
    required this.title,
    required this.body,
    required this.dateLabel,
    required this.time,
    this.isUnread = false,
    this.fullBody,
  });

  NotificationItem copyWith({bool? isUnread}) => NotificationItem(
    type: type,
    title: title,
    body: body,
    dateLabel: dateLabel,
    time: time,
    isUnread: isUnread ?? this.isUnread,
    fullBody: fullBody,
  );
}
