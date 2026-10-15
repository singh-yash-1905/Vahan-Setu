import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _storageKey = 'vahan_setu_notifications';

  // Diagnostic key for checking the current FCM token.
  static const String _fcmTokenStorageKey = 'vahan_setu_fcm_token';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'document_expiry_channel',
    'Document Expiry Notifications',
    description: 'Reminders about documents, taxes, and fleet activity',
    importance: Importance.high,
  );

  static final ValueNotifier<List<Map<String, dynamic>>> notifications =
      ValueNotifier([]);

  static final ValueNotifier<Map<String, dynamic>?> pendingNavigation =
      ValueNotifier(null);

  static bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _loadNotifications();

    final permissionSettings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      '[FCM] Notification authorization status: '
      '${permissionSettings.authorizationStatus}',
    );

    // Retrieve and log the current token for release-build testing.
    await getFcmToken();

    // Keep track of token changes, including after reinstall or refresh.
    _fcm.onTokenRefresh.listen(
      (newToken) async {
        debugPrint('========== FCM TOKEN REFRESHED ==========');
        debugPrint('[FCM_TOKEN] $newToken');
        debugPrint('==========================================');

        try {
          final preferences = await SharedPreferences.getInstance();
          await preferences.setString(_fcmTokenStorageKey, newToken);
        } catch (error) {
          debugPrint('[FCM] Failed to save refreshed token: $error');
        }
      },
      onError: (Object error) {
        debugPrint('[FCM] Token refresh stream error: $error');
      },
    );

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        _handleNotificationTap(response.payload);
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((message) async {
      if (!await _hasAuthenticatedSession()) {
        debugPrint('[FCM] Ignoring foreground message: no active session.');
        return;
      }

      _logMessage('FOREGROUND FCM MESSAGE', message);

      final notification = message.notification;

      final data = <String, dynamic>{
        ...message.data,
        'title': notification?.title ?? 'Vahan Setu Notification',
        'body': notification?.body ?? '',
        'messageId': message.messageId ?? '',
      };

      await _saveNotification(data);

      // Data-only messages are saved without displaying a local alert.
      if (notification == null) return;

      // Recheck the session before showing the notification.
      if (!await _hasAuthenticatedSession()) {
        debugPrint('[FCM] Session ended before local notification display.');
        return;
      }

      await _localNotifications.show(
        id:
            message.messageId?.hashCode ??
            DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
        title: notification.title ?? 'Vahan Setu Notification',
        body: notification.body ?? '',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: jsonEncode(data),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) async {
      if (!await _hasAuthenticatedSession()) {
        pendingNavigation.value = null;
        debugPrint('[FCM] Ignoring notification tap: no active session.');
        return;
      }

      _logMessage('BACKGROUND NOTIFICATION TAP', message);

      final data = _messageToData(message);
      await _saveNotification(data);

      if (await _hasAuthenticatedSession()) {
        _handleNotificationData(data);
      }
    });

    final initialMessage = await _fcm.getInitialMessage();

    if (initialMessage != null) {
      if (await _hasAuthenticatedSession()) {
        _logMessage('TERMINATED APP NOTIFICATION TAP', initialMessage);

        final data = _messageToData(initialMessage);
        await _saveNotification(data);

        if (await _hasAuthenticatedSession()) {
          _handleNotificationData(data);
        }
      } else {
        pendingNavigation.value = null;
        debugPrint('[FCM] Ignoring launch notification: no active session.');
      }
    }

    debugPrint('NotificationService initialized successfully.');
  }

  /// Gets the current FCM token, logs it, and saves it locally
  /// to help diagnose notification delivery in release builds.
  Future<String?> getFcmToken() async {
    try {
      final token = await _fcm.getToken();

      if (token == null || token.isEmpty) {
        debugPrint(
          '[FCM_TOKEN] Token is null or empty. '
          'Check Firebase initialization and device connectivity.',
        );
        return null;
      }

      debugPrint('========== CURRENT FCM TOKEN ==========');
      debugPrint('[FCM_TOKEN] $token');
      debugPrint('========================================');

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_fcmTokenStorageKey, token);

      return token;
    } catch (error, stackTrace) {
      debugPrint('[FCM_TOKEN] Failed to retrieve token: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  /// Returns the last FCM token saved by this service.
  /// This is useful for diagnostics; it does not guarantee that
  /// the saved token is still the current registration token.
  static Future<String?> getSavedFcmToken() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString(_fcmTokenStorageKey);
    } catch (error) {
      debugPrint('[FCM_TOKEN] Failed to read saved token: $error');
      return null;
    }
  }

  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;

  static Future<bool> _hasAuthenticatedSession() async {
    try {
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'auth_token');

      return token != null && token.isNotEmpty;
    } catch (error) {
      debugPrint('[FCM] Could not verify login status: $error');
      return false;
    }
  }

  /// Clears pending notification navigation and visible local notifications
  /// when the user logs out. The backend token removal is handled by AuthBloc.
  static Future<void> clearForLogout() async {
    pendingNavigation.value = null;

    try {
      await FlutterLocalNotificationsPlugin().cancelAll();
      debugPrint('[FCM] Visible local notifications cancelled.');
    } catch (error) {
      debugPrint('[FCM] Failed to cancel local notifications: $error');
    }

    try {
      await FirebaseMessaging.instance.deleteToken();

      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_fcmTokenStorageKey);

      debugPrint('[FCM] Local FCM token deleted.');
    } catch (error) {
      debugPrint('[FCM] Failed to delete local FCM token: $error');
    }
  }

  Map<String, dynamic> _messageToData(RemoteMessage message) {
    return {
      ...message.data,
      'title': message.notification?.title ?? 'Vahan Setu Notification',
      'body': message.notification?.body ?? '',
      'messageId': message.messageId ?? '',
    };
  }

  void _logMessage(String source, RemoteMessage message) {
    debugPrint('========== $source ==========');
    debugPrint('Message ID: ${message.messageId}');
    debugPrint('Title: ${message.notification?.title}');
    debugPrint('Body: ${message.notification?.body}');
    debugPrint('Data: ${message.data}');
    debugPrint('============================================');
  }

  Future<void> _handleNotificationTap(String? payload) async {
    if (!await _hasAuthenticatedSession()) {
      pendingNavigation.value = null;
      debugPrint('[FCM] Ignoring local notification tap: no active session.');
      return;
    }

    if (payload == null || payload.isEmpty) {
      debugPrint('Notification payload is empty.');
      return;
    }

    try {
      final decoded = jsonDecode(payload);

      if (decoded is Map) {
        if (await _hasAuthenticatedSession()) {
          _handleNotificationData(Map<String, dynamic>.from(decoded));
        } else {
          pendingNavigation.value = null;
        }
      } else {
        debugPrint('Invalid notification payload format.');
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to decode notification payload: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    debugPrint('========== NOTIFICATION TAP ==========');
    debugPrint('Data: $data');
    debugPrint('Destination: ${data['destination']}');
    debugPrint('Type: ${data['type']}');
    debugPrint('Document ID: ${data['documentId']}');
    debugPrint('=======================================');

    pendingNavigation.value = Map<String, dynamic>.from(data);
  }

  Future<void> _loadNotifications() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_storageKey);

      if (stored == null || stored.isEmpty) return;

      final decoded = jsonDecode(stored);

      if (decoded is List) {
        notifications.value = decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (error) {
      debugPrint('Failed to load notification history: $error');
    }
  }

  Future<void> _saveNotification(Map<String, dynamic> data) async {
    if (!await _hasAuthenticatedSession()) return;

    final messageId = data['messageId']?.toString();

    // Avoid duplicates when a notification is received and later tapped.
    if (messageId != null &&
        messageId.isNotEmpty &&
        notifications.value.any(
          (item) => item['messageId']?.toString() == messageId,
        )) {
      return;
    }

    final entry = <String, dynamic>{
      ...data,
      'messageId':
          messageId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      'timestamp': DateTime.now().toIso8601String(),
      'read': false,
    };

    notifications.value = [entry, ...notifications.value];

    // Keep local history bounded.
    if (notifications.value.length > 200) {
      notifications.value = notifications.value.take(200).toList();
    }

    await _persistNotifications();
  }

  Future<void> _persistNotifications() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setString(_storageKey, jsonEncode(notifications.value));
    } catch (error) {
      debugPrint('Failed to save notification history: $error');
    }
  }

  static int get unreadCount =>
      notifications.value.where((item) => item['read'] != true).length;

  static Future<void> markAsRead(String messageId) async {
    notifications.value = notifications.value.map((item) {
      if (item['messageId']?.toString() == messageId) {
        return {...item, 'read': true};
      }
      return item;
    }).toList();

    await _persistStaticNotifications();
  }

  static Future<void> markAllAsRead() async {
    notifications.value = notifications.value
        .map((item) => {...item, 'read': true})
        .toList();

    await _persistStaticNotifications();
  }

  static Future<void> _persistStaticNotifications() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setString(_storageKey, jsonEncode(notifications.value));
    } catch (error) {
      debugPrint('Failed to update notification history: $error');
    }
  }

  // Allows the background FCM handler to save incoming notifications.
  static Future<void> recordBackgroundMessage(RemoteMessage message) async {
    try {
      if (!await _hasAuthenticatedSession()) {
        debugPrint('[FCM] Ignoring background message: no active session.');
        return;
      }

      await _loadBackgroundHistoryIfNeeded();

      if (!await _hasAuthenticatedSession()) return;

      final data = <String, dynamic>{
        ...message.data,
        'title': message.notification?.title ?? 'Vahan Setu Notification',
        'body': message.notification?.body ?? '',
        'messageId':
            message.messageId ??
            DateTime.now().microsecondsSinceEpoch.toString(),
      };

      final id = data['messageId'].toString();

      if (notifications.value.any(
        (item) => item['messageId']?.toString() == id,
      )) {
        return;
      }

      notifications.value = [
        {...data, 'timestamp': DateTime.now().toIso8601String(), 'read': false},
        ...notifications.value,
      ];

      if (notifications.value.length > 200) {
        notifications.value = notifications.value.take(200).toList();
      }

      await _persistStaticNotifications();
    } catch (error) {
      debugPrint('Failed to store background notification: $error');
    }
  }

  static Future<void> _loadBackgroundHistoryIfNeeded() async {
    if (notifications.value.isNotEmpty) return;

    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_storageKey);

    if (stored == null || stored.isEmpty) return;

    final decoded = jsonDecode(stored);

    if (decoded is List) {
      notifications.value = decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
  }
}
