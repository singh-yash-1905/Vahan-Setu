abstract class NotificationEvent {}

class TriggerComplianceScanEvent extends NotificationEvent {
  final int days;
  TriggerComplianceScanEvent({this.days = 7});
}

class FetchNotificationsEvent extends NotificationEvent {
  final bool unreadOnly;
  final int skip;
  final int limit;

  FetchNotificationsEvent({
    this.unreadOnly = false,
    this.skip = 0,
    this.limit = 50,
  });
}

class MarkNotificationAsReadEvent extends NotificationEvent {
  final int notificationId;
  MarkNotificationAsReadEvent(this.notificationId);
}

class MarkAllNotificationsAsReadEvent extends NotificationEvent {}

class DeleteNotificationEvent extends NotificationEvent {
  final int notificationId;
  DeleteNotificationEvent(this.notificationId);
}
