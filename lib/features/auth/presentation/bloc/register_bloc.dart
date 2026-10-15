import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/repository/auth_repo/register_repository.dart';
import '../../../../service/notification_service.dart';
import 'register_event.dart';
import 'register_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc(this.authRepository) : super(AuthInitial()) {
    on<LoginRequested>(_onLoginRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<FetchAdminProfile>(_onFetchAdminProfile);
    on<ChangePasswordRequested>(_onChangePasswordRequested);
    on<FetchUserByIdEvent>(_onFetchUserById);
    on<AddDeviceTokenRequested>(_onAddDeviceToken);
    on<RemoveDeviceTokenRequested>(_onRemoveDeviceToken);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      await authRepository.login(email: event.email, password: event.password);
      emit(AuthAuthenticated());
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onRegisterRequested(
    RegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final String apiRole = event.role == 'Admin (Auditor & Approver)'
          ? 'admin'
          : event.role.toLowerCase();

      await authRepository.register(
        accessCode: event.accessCode,
        email: event.email,
        name: event.name,
        password: event.password,
        phone: event.phone,
        role: apiRole,
      );

      emit(AuthAuthenticated());
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      // Remove this device's token while the auth token is still available.
      try {
        final deviceToken = await FirebaseMessaging.instance.getToken().timeout(
          const Duration(seconds: 10),
        );

        if (deviceToken != null && deviceToken.isNotEmpty) {
          await authRepository
              .removeDeviceToken(deviceToken)
              .timeout(const Duration(seconds: 10));

          debugPrint('[FCM] Device token removed from backend.');
        }
      } catch (e) {
        // Do not block local logout if the backend is unavailable.
        debugPrint('[FCM] Backend token removal failed: $e');
      }

      // The repository clears auth_token and refresh_token in its finally.
      await authRepository.logout();
    } catch (e) {
      debugPrint('[AUTH] Logout error: $e');
    } finally {
      // Prevent pending notification taps and local notifications from
      // carrying over into the logged-out session.
      try {
        await NotificationService.clearForLogout();
      } catch (e) {
        debugPrint('[FCM] Local notification cleanup failed: $e');
      }

      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onFetchAdminProfile(
    FetchAdminProfile event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final user = await authRepository.getCurrentUser();
      emit(AuthProfileLoaded(user));
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onChangePasswordRequested(
    ChangePasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      await authRepository.changePassword(
        oldPassword: event.oldPassword,
        newPassword: event.newPassword,
      );
      emit(AuthPasswordChanged());
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onFetchUserById(
    FetchUserByIdEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(UserDetailLoading());

    try {
      final user = await authRepository.getUserById(event.userId);
      emit(UserDetailLoaded(user));
    } catch (e) {
      emit(UserDetailError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onAddDeviceToken(
    AddDeviceTokenRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(DeviceTokenLoading());

    try {
      await authRepository.addDeviceToken(event.deviceToken);
      emit(DeviceTokenAdded());
    } catch (e) {
      emit(DeviceTokenError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onRemoveDeviceToken(
    RemoveDeviceTokenRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(DeviceTokenLoading());

    try {
      await authRepository.removeDeviceToken(event.deviceToken);
      emit(DeviceTokenRemoved());
    } catch (e) {
      emit(DeviceTokenError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
