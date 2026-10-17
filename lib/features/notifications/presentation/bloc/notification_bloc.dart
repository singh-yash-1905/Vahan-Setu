import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/core/repository/notification_repo/notification_repository.dart';
import 'package:vahan_setu/service/notification_service.dart';

import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository _repository;

  NotificationBloc(this._repository) : super(NotificationInitial()) {
    on<TriggerComplianceScanEvent>(_onTriggerComplianceScan);
    on<FetchNotificationsEvent>(_onFetchNotifications);
    on<MarkNotificationAsReadEvent>(_onMarkNotificationAsRead);
    on<MarkAllNotificationsAsReadEvent>(_onMarkAllNotificationsAsRead);
    on<DeleteNotificationEvent>(_onDeleteNotification);
  }

  Future<void> _onTriggerComplianceScan(
    TriggerComplianceScanEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());

    try {
      final result = await _repository.triggerComplianceScan(days: event.days);
      emit(ComplianceScanSuccess(result));
    } catch (e) {
      emit(NotificationError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onFetchNotifications(
    FetchNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());

    try {
      final inbox = await _repository.getNotifications(
        unreadOnly: event.unreadOnly,
        skip: event.skip,
        limit: event.limit,
      );

      NotificationService.updateServerUnreadCount(inbox.unreadCount);
      emit(NotificationInboxLoaded(inbox));
    } catch (e) {
      emit(NotificationError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onMarkNotificationAsRead(
    MarkNotificationAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      await _repository.markAsRead(event.notificationId);

      final inbox = await _repository.getNotifications();

      NotificationService.updateServerUnreadCount(inbox.unreadCount);
      emit(NotificationInboxLoaded(inbox));
    } catch (e) {
      emit(NotificationError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onMarkAllNotificationsAsRead(
    MarkAllNotificationsAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());

    try {
      final message = await _repository.markAllAsRead();

      // Update immediately; confirm the final count after refetching.
      NotificationService.updateServerUnreadCount(0);
      emit(NotificationActionSuccess(message));

      final inbox = await _repository.getNotifications();

      NotificationService.updateServerUnreadCount(inbox.unreadCount);
      emit(NotificationInboxLoaded(inbox));
    } catch (e) {
      emit(NotificationError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onDeleteNotification(
    DeleteNotificationEvent event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      final message = await _repository.deleteNotification(
        event.notificationId,
      );
      emit(NotificationActionSuccess(message));

      final inbox = await _repository.getNotifications();

      NotificationService.updateServerUnreadCount(inbox.unreadCount);
      emit(NotificationInboxLoaded(inbox));
    } catch (e) {
      emit(NotificationError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
