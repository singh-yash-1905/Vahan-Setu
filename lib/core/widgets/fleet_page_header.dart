import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../../features/notifications/presentation/pages/notification_center_screen.dart';
import '../../service/notification_service.dart';

class FleetPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onRefresh;
  final VoidCallback? onMenuTap;
  final List<Widget>? actions;

  const FleetPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onRefresh,
    this.onMenuTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (onMenuTap != null) ...[
              Material(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: onMenuTap,
                  borderRadius: BorderRadius.circular(11),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.menu_rounded,
                      size: 20,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textLight.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            if (actions != null && actions!.isNotEmpty) ...[
              ...actions!,
              const SizedBox(width: 4),
            ],

            // Notification bell and unread badge.
            ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: NotificationService.notifications,
              builder: (context, items, _) {
                final unreadCount = items
                    .where((item) => item['read'] != true)
                    .length;

                return Material(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationCenterScreen(),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.notifications_none_rounded,
                            size: 22,
                            color: AppColors.textLight,
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 3,
                              top: 3,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.error,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.primaryDark,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            if (onRefresh != null) ...[
              const SizedBox(width: 8),
              Material(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: onRefresh,
                  borderRadius: BorderRadius.circular(11),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
