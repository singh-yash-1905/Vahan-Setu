import 'package:flutter/material.dart';

import 'package:vahan_setu/core/theme/app_colors.dart';
import 'package:vahan_setu/service/notification_service.dart';

class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  IconData _iconFor(Map<String, dynamic> notification) {
    final type = notification['type']?.toString().toLowerCase() ?? '';

    if (type.contains('reupload')) return Icons.upload_file_rounded;
    if (type.contains('tax')) return Icons.receipt_long_rounded;
    if (type.contains('vehicle')) return Icons.local_shipping_rounded;
    if (type.contains('expired')) return Icons.event_busy_rounded;
    if (type.contains('document')) return Icons.description_rounded;

    return Icons.notifications_active_rounded;
  }

  String _formatTime(dynamic value) {
    if (value == null) return 'Recently';

    final date = DateTime.tryParse(value.toString())?.toLocal();

    if (date == null) return 'Recently';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    }
    if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    }
    if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.textLight,
        actions: [
          TextButton(
            onPressed: () => NotificationService.markAllAsRead(),
            child: const Text(
              'Mark all read',
              style: TextStyle(color: AppColors.textLight),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: NotificationService.notifications,
        builder: (context, items, _) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 58,
                      color: AppColors.textSecondary.withValues(alpha: 0.55),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No notifications yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Document alerts and fleet updates will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final id = item['messageId']?.toString() ?? '';
              final isUnread = item['read'] != true;
              final title =
                  item['title']?.toString() ?? 'Vahan Setu Notification';
              final body = item['body']?.toString() ?? '';

              return Material(
                color: isUnread
                    ? AppColors.primary.withValues(alpha: 0.06)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    await NotificationService.markAsRead(id);

                    if (!context.mounted) return;

                    // Send the selected notification to the dashboard router.
                    Navigator.pop(context);
                    NotificationService.pendingNavigation.value =
                        Map<String, dynamic>.from(item);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isUnread
                            ? AppColors.primary.withValues(alpha: 0.22)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconFor(item),
                            color: AppColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: TextStyle(
                                        fontWeight: isUnread
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: AppColors.primaryDark,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (isUnread)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(
                                        left: 8,
                                        top: 5,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: AppColors.accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              if (body.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  body,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                _formatTime(item['timestamp']),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
