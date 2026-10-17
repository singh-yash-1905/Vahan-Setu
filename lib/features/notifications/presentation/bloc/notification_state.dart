import '../../data/notification_model.dart';

abstract class NotificationState {}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class NotificationInboxLoaded extends NotificationState {
  final NotificationInboxModel inbox;
  NotificationInboxLoaded(this.inbox);
}

class ComplianceScanSuccess extends NotificationState {
  final ComplianceScanResponseModel result;
  ComplianceScanSuccess(this.result);
}

class NotificationError extends NotificationState {
  final String message;
  NotificationError(this.message);
}

class NotificationActionSuccess extends NotificationState {
  final String message;
  NotificationActionSuccess(this.message);
}
