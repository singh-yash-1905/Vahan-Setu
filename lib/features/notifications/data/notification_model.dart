class ComplianceScanResponseModel {
  final String message;
  final int notificationsSent;
  final int expiringDocumentsNotified;
  final int overdueTaxesNotified;
  final int daysThreshold;

  ComplianceScanResponseModel({
    required this.message,
    required this.notificationsSent,
    required this.expiringDocumentsNotified,
    required this.overdueTaxesNotified,
    required this.daysThreshold,
  });

  factory ComplianceScanResponseModel.fromJson(Map<String, dynamic> json) {
    return ComplianceScanResponseModel(
      message: json['message'] ?? '',
      notificationsSent: json['notifications_sent'] ?? 0,
      expiringDocumentsNotified: json['expiring_documents_notified'] ?? 0,
      overdueTaxesNotified: json['overdue_taxes_notified'] ?? 0,
      daysThreshold: json['days_threshold'] ?? 7,
    );
  }
}

class NotificationModel {
  final int id;
  final int userId;
  final String title;
  final String body;
  final String? notificationType;
  final Map<String, dynamic>? dataPayload;
  final bool isRead;
  final String? readAt;
  final String createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.notificationType,
    this.dataPayload,
    required this.isRead,
    this.readAt,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      notificationType: json['notification_type'],
      dataPayload: json['data_payload'] as Map<String, dynamic>?,
      isRead: json['is_read'] ?? false,
      readAt: json['read_at'],
      createdAt: json['created_at'] ?? '',
    );
  }
}

class NotificationInboxModel {
  final int unreadCount;
  final int totalCount;
  final List<NotificationModel> notifications;

  NotificationInboxModel({
    required this.unreadCount,
    required this.totalCount,
    required this.notifications,
  });

  factory NotificationInboxModel.fromJson(Map<String, dynamic> json) {
    return NotificationInboxModel(
      unreadCount: json['unread_count'] ?? 0,
      totalCount: json['total_count'] ?? 0,
      notifications:
          (json['notifications'] as List<dynamic>?)
              ?.map(
                (e) => NotificationModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }
}
