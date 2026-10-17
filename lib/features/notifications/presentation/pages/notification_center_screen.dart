import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../../core/theme/app_colors.dart';
import '../../../../service/notification_service.dart';
import '../../data/notification_model.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  State<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(FetchNotificationsEvent());
  }

  void _markAllAsRead() {
    NotificationService.updateServerUnreadCount(0);
    context.read<NotificationBloc>().add(MarkAllNotificationsAsReadEvent());
  }

  String _normalize(String? value) {
    return (value ?? '')
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
  }

  void _handleNotificationTap(NotificationModel notif) {
    if (!notif.isRead) {
      final currentState = context.read<NotificationBloc>().state;

      if (currentState is NotificationInboxLoaded) {
        NotificationService.updateServerUnreadCount(
          currentState.inbox.unreadCount - 1,
        );
      }

      context.read<NotificationBloc>().add(
        MarkNotificationAsReadEvent(notif.id),
      );
    }

    final payload = <String, dynamic>{
      ...?notif.dataPayload,
      'title': notif.title,
      'body': notif.body,
      'notification_id': notif.id,
      if (notif.notificationType != null)
        'notification_type': notif.notificationType,
    };

    final payloadType = _normalize(payload['type']?.toString());
    final notificationType = _normalize(notif.notificationType);
    final payloadNotificationType = _normalize(
      payload['notification_type']?.toString(),
    );
    final destination = _normalize(payload['destination']?.toString());
    final title = _normalize(notif.title);
    final body = _normalize(notif.body);

    final allTypes = [
      payloadType,
      notificationType,
      payloadNotificationType,
      destination,
      title,
      body,
    ].join('_');

    final isReuploadNotification =
        allTypes.contains('reupload') || allTypes.contains('re_upload');

    final isFastagNotification =
        allTypes.contains('fastag') || allTypes.contains('fast_tag');

    final isExpiredDocumentNotification =
        allTypes.contains('document_expired') ||
        allTypes.contains('document_expiry');

    final isExpiringDocumentNotification = allTypes.contains(
      'document_expiring',
    );

    if (isReuploadNotification) {
      payload['destination'] = 'documents';
      payload['tabIndex'] = 2;
      payload['type'] = 'reupload_requested';
    } else if (isExpiredDocumentNotification) {
      payload['destination'] = 'documents';
      payload['tabIndex'] = 1;
    } else if (isExpiringDocumentNotification) {
      payload['destination'] = 'documents';
      payload['tabIndex'] = 0;
    } else if (isFastagNotification) {
      payload['destination'] = 'vehicles';
      payload['tabIndex'] = 1;
    }

    NotificationService.pendingNavigation.value = payload;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  DateTime? _parseCreatedAt(String value) {
    final timestamp = value.trim();

    if (timestamp.isEmpty) return null;

    try {
      final parsed = DateTime.parse(timestamp);

      // The API may send UTC timestamps without a timezone suffix.
      // Interpret those timestamps as UTC before converting to local time.
      final hasTimezone = RegExp(
        r'(Z|[+-]\d{2}:\d{2})$',
        caseSensitive: false,
      ).hasMatch(timestamp);

      if (!parsed.isUtc && !hasTimezone) {
        return DateTime.utc(
          parsed.year,
          parsed.month,
          parsed.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
          parsed.millisecond,
          parsed.microsecond,
        ).toLocal();
      }

      return parsed.toLocal();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Notification Center',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
        ),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.textLight,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded),
            tooltip: 'Mark all as read',
            onPressed: _markAllAsRead,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (context, state) {
          if (state is NotificationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }

          if (state is NotificationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
              ),
            );
          }

          if (state is NotificationInboxLoaded) {
            NotificationService.updateServerUnreadCount(
              state.inbox.unreadCount,
            );
          }
        },
        buildWhen: (previous, current) =>
            current is NotificationLoading ||
            current is NotificationInboxLoaded,
        builder: (context, state) {
          if (state is NotificationLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          if (state is NotificationInboxLoaded) {
            final notifications = state.inbox.notifications;

            if (notifications.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark.withValues(alpha: 0.06),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          size: 36,
                          color: AppColors.primaryDark.withValues(alpha: 0.55),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'You’re all caught up',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'New notifications will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.primaryDark.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                final bloc = context.read<NotificationBloc>();
                bloc.add(FetchNotificationsEvent());

                await bloc.stream.firstWhere(
                  (nextState) =>
                      nextState is NotificationInboxLoaded ||
                      nextState is NotificationError,
                );
              },
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  return _buildNotificationCard(context, notifications[index]);
                },
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel notif) {
    final createdAt = _parseCreatedAt(notif.createdAt);
    final now = DateTime.now();

    final timeAgo = createdAt == null
        ? ''
        : timeago.format(createdAt, clock: now, allowFromNow: true);

    IconData iconData = Icons.notifications_active_rounded;
    Color iconColor = AppColors.primary;

    final notificationType = _normalize(notif.notificationType);
    final combinedText = _normalize('${notif.title} ${notif.body}');

    if (notificationType == 'tax_alert' ||
        notificationType == 'tax_due' ||
        combinedText.contains('tax')) {
      iconData = Icons.receipt_long_rounded;
      iconColor = AppColors.warning;
    } else if (notificationType == 'document_expiring' ||
        notificationType == 'document_expiry' ||
        combinedText.contains('document_expir')) {
      iconData = Icons.description_outlined;
      iconColor = AppColors.error;
    } else if (combinedText.contains('reupload') ||
        combinedText.contains('re_upload')) {
      iconData = Icons.upload_file_rounded;
      iconColor = AppColors.primary;
    } else if (combinedText.contains('fastag') ||
        combinedText.contains('fast_tag')) {
      iconData = Icons.local_shipping_outlined;
      iconColor = AppColors.accent;
    }

    return Dismissible(
      key: ValueKey(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 25),
            SizedBox(height: 4),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) {
        if (!notif.isRead) {
          NotificationService.updateServerUnreadCount(
            NotificationService.serverUnreadCount.value - 1,
          );
        }

        context.read<NotificationBloc>().add(DeleteNotificationEvent(notif.id));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: notif.isRead
                ? AppColors.border.withValues(alpha: 0.65)
                : AppColors.accent.withValues(alpha: 0.45),
            width: notif.isRead ? 0.8 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(
                alpha: notif.isRead ? 0.025 : 0.045,
              ),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _handleNotificationTap(notif),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconData, color: iconColor, size: 23),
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
                                notif.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  color: AppColors.primaryDark,
                                  fontWeight: notif.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!notif.isRead) ...[
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          notif.body,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppColors.primaryDark.withValues(
                              alpha: 0.68,
                            ),
                          ),
                        ),
                        if (timeAgo.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 13,
                                color: AppColors.primaryDark.withValues(
                                  alpha: 0.48,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                timeAgo,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.primaryDark.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (!notif.isRead)
                                Text(
                                  'NEW',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 0.6,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
