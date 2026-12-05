import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/notification_controller.dart';
import '../models/notification_item.dart';

const _cream = AppColors.accentKrem;
const _bodyColor = Color(0xFF696969);
const _unreadBg = Color(0xFFFBF3F4);
const _line = Color(0xFFF0EBED);

TextStyle _poppins(
  double size,
  FontWeight weight, {
  Color color = AppColors.textDark,
  double? height,
}) => GoogleFonts.poppins(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

class NotificationView extends GetView<NotificationController> {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _Header(controller: controller),
          Expanded(
            child: Obx(() {
              final items = controller.items;
              if (items.isEmpty) {
                return Center(
                  child: Text(
                    'Belum ada notifikasi',
                    style: _poppins(12, FontWeight.w400, color: _bodyColor),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: items.length,
                itemBuilder: (_, i) => _NotificationTile(
                  item: items[i],
                  showDate:
                      i == 0 || items[i - 1].dateLabel != items[i].dateLabel,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final topPad = top > 0 ? top : 32.0;
    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.only(top: topPad),
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    'Notifikasi',
                    style: _poppins(16, FontWeight.w500, color: Colors.white),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Obx(
                      () => controller.unreadInCurrentTab == 0
                          ? const SizedBox.shrink()
                          : InkWell(
                              onTap: controller.markAllReadInCurrentTab,
                              child: Tooltip(
                                message: 'Tandai semua dibaca',
                                child: const Icon(
                                  Icons.done_all,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: Get.back,
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: SvgPicture.asset(
                          'assets/icons/profile_back.svg',
                          width: 24,
                          height: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Obx(
            () => Row(
              children: [
                _Tab(
                  label: 'Transaksi',
                  badge: controller.unreadCount(NotificationType.transaction),
                  active: controller.tabIndex.value == 0,
                  onTap: () => controller.selectTab(0),
                ),
                _Tab(
                  label: 'Informasi',
                  badge: controller.unreadCount(NotificationType.info),
                  active: controller.tabIndex.value == 1,
                  onTap: () => controller.selectTab(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });
  final String label;
  final int badge;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 43,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: _poppins(
                        12,
                        active ? FontWeight.w500 : FontWeight.w400,
                        color: active ? _cream : Colors.white,
                        height: 1,
                      ),
                    ),
                    if (badge > 0) ...[
                      const SizedBox(width: 6),
                      _CountBadge(badge),
                    ],
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 2,
                color: active ? _cream : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.showDate});
  final NotificationItem item;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final unread = item.isUnread;
    final controller = Get.find<NotificationController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDate)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Text(
              item.dateLabel,
              style: _poppins(12, FontWeight.w600, height: 1),
            ),
          ),
        Material(
          color: unread ? _unreadBg : Colors.white,
          child: InkWell(
            onTap: () => controller.openDetail(item),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Penanda belum dibaca: garis aksen di tepi kiri
                  Container(
                    width: 4,
                    color: unread ? AppColors.primary : Colors.transparent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 20, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Icon(type: item.type),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: _poppins(
                                          13,
                                          unread
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      item.time,
                                      style: _poppins(
                                        10,
                                        unread
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: unread
                                            ? AppColors.primary
                                            : _bodyColor,
                                        height: 1,
                                      ),
                                    ),
                                    if (unread) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _poppins(
                                    12,
                                    FontWeight.w400,
                                    color: unread
                                        ? AppColors.textDark
                                        : _bodyColor,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          indent: 20,
          endIndent: 20,
          color: _line,
        ),
      ],
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon({required this.type});
  final NotificationType type;

  @override
  Widget build(BuildContext context) {
    final isInfo = type == NotificationType.info;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isInfo ? _cream : const Color(0xFFFDF2F2),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(
        isInfo
            ? Icons.campaign_outlined
            : Icons.account_balance_wallet_outlined,
        size: 22,
        color: AppColors.primary,
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count);
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFF383C),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: _poppins(9, FontWeight.w700, color: Colors.white, height: 1),
      ),
    );
  }
}
