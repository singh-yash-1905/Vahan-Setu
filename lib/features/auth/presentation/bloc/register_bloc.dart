import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/repository/auth_repo/register_repository.dart';
import '../../../../service/notification_service.dart';
import 'register_event.dart';
import 'register_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  bool _isLoggedIn = false;
  int _sessionGeneration = 0;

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

      _isLoggedIn = true;
      final generation = ++_sessionGeneration;

      emit(AuthAuthenticated());

      // Start registration in the background so login and navigation
      // do not wait for the 20-second delay.
      unawaited(_registerDeviceTokenAfterDelay(generation));
    } catch (e) {
      _isLoggedIn = false;
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _registerDeviceTokenAfterDelay(int generation) async {
    try {
      debugPrint('[FCM-DIAG] Login successful; waiting 20 seconds...');

      await Future<void>.delayed(const Duration(seconds: 20));

      // Do not register a token if the user logged out during the delay.
      if (!_isLoggedIn || generation != _sessionGeneration) {
        debugPrint(
          '[FCM-DIAG] Registration cancelled: session is no longer active.',
        );
        return;
      }

      debugPrint('[FCM-DIAG] Requesting current FCM token...');

      final deviceToken = await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 20),
      );

      if (!_isLoggedIn || generation != _sessionGeneration) {
        debugPrint('[FCM-DIAG] Session changed while retrieving token.');
        return;
      }

      if (deviceToken == null || deviceToken.isEmpty) {
        debugPrint('[FCM-DIAG] ERROR: FCM token is empty.');
        return;
      }

      debugPrint('[FCM-DIAG] FCM token retrieved successfully.');
      debugPrint('[FCM-DIAG] Dispatching device-token registration.');

      add(AddDeviceTokenRequested(deviceToken));
    } on TimeoutException {
      debugPrint('[FCM-DIAG] ERROR: FCM token request timed out.');
    } catch (e, stackTrace) {
      debugPrint('[FCM-DIAG] ERROR registering FCM token: $e');
      debugPrintStack(stackTrace: stackTrace);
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
    // Invalidate any delayed registration immediately.
    _isLoggedIn = false;
    ++_sessionGeneration;

    emit(AuthLoading());

    try {
      // Remove the device token before authRepository.logout()
      // clears the authentication credentials.
      try {
        final deviceToken = await FirebaseMessaging.instance.getToken().timeout(
          const Duration(seconds: 10),
        );

        if (deviceToken != null && deviceToken.isNotEmpty) {
          await authRepository
              .removeDeviceToken(deviceToken)
              .timeout(const Duration(seconds: 10));

          debugPrint('[FCM] Device token removed from backend.');
        } else {
          debugPrint('[FCM] No device token available for removal.');
        }
      } catch (e) {
        // A backend failure must not prevent local logout.
        debugPrint('[FCM] Backend token removal failed: $e');
      }

      await authRepository.logout();
    } catch (e) {
      debugPrint('[AUTH] Logout error: $e');
    } finally {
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
    // Ignore queued registration events after logout.
    if (!_isLoggedIn) {
      debugPrint('[FCM] Token registration skipped: user is logged out.');
      return;
    }

    emit(DeviceTokenLoading());

    try {
      await authRepository.addDeviceToken(event.deviceToken);
      debugPrint('[FCM] Device token registered successfully.');
      emit(DeviceTokenAdded());
    } catch (e) {
      debugPrint('[FCM] Device token registration failed: $e');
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
