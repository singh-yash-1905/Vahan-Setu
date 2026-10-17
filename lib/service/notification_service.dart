import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _storageKey = 'vahan_setu_notifications';
  static const String _fcmTokenStorageKey = 'vahan_setu_fcm_token';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'document_expiry_channel',
    'Document Expiry Notifications',
    description: 'Reminders about documents, taxes, and fleet activity',
    importance: Importance.high,
  );

  // Locally stored FCM notification history.
  static final ValueNotifier<List<Map<String, dynamic>>> notifications =
      ValueNotifier([]);

  // Unread count from the backend notification inbox.
  static final ValueNotifier<int> serverUnreadCount = ValueNotifier(0);

  static void updateServerUnreadCount(int count) {
    final safeCount = count < 0 ? 0 : count;

    if (serverUnreadCount.value != safeCount) {
      serverUnreadCount.value = safeCount;
    }
  }

  static final ValueNotifier<Map<String, dynamic>?> pendingNavigation =
      ValueNotifier(null);

  static bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      debugPrint('[FCM] NotificationService already initialized.');
      return;
    }

    debugPrint('[FCM] Initializing NotificationService...');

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

    await getFcmToken();

    _fcm.onTokenRefresh.listen(
      (newToken) async {
        debugPrint('[FCM] FCM token refreshed.');

        try {
          final preferences = await SharedPreferences.getInstance();
          await preferences.setString(_fcmTokenStorageKey, newToken);
          debugPrint('[FCM] Refreshed token saved locally.');
        } catch (error, stackTrace) {
          debugPrint('[FCM] Failed to save refreshed token: $error');
          debugPrintStack(stackTrace: stackTrace);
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
        debugPrint('[FCM] Local notification tapped.');
        _handleNotificationTap(response.payload);
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    debugPrint('[FCM] Local notification channel initialized: ${_channel.id}');

    FirebaseMessaging.onMessage.listen(
      (message) async {
        debugPrint('========== FOREGROUND FCM MESSAGE RECEIVED ==========');
        debugPrint('[FCM] Message ID: ${message.messageId ?? "null"}');
        debugPrint('[FCM] Data keys: ${message.data.keys.toList()}');
        debugPrint(
          '[FCM] Contains notification payload: '
          '${message.notification != null}',
        );
        debugPrint(
          '[FCM] Notification title: '
          '${message.notification?.title ?? "null"}',
        );
        debugPrint(
          '[FCM] Notification body present: '
          '${message.notification?.body?.isNotEmpty == true}',
        );

        try {
          final hasSession = await _hasAuthenticatedSession();

          debugPrint('[FCM] Authenticated session exists: $hasSession');

          if (!hasSession) {
            debugPrint(
              '[FCM] Message ignored because no authenticated session exists.',
            );
            return;
          }

          final notification = message.notification;

          final data = <String, dynamic>{
            ...message.data,
            'title': notification?.title ?? 'Vahan Setu Notification',
            'body': notification?.body ?? '',
            'messageId': message.messageId ?? '',
          };

          await _saveNotification(data);
          debugPrint('[FCM] Notification saved to local history.');

          if (notification == null) {
            debugPrint(
              '[FCM] No notification payload received. '
              'The existing handler will not display a local notification '
              'for this data-only message.',
            );
            return;
          }

          debugPrint('[FCM] Attempting to display local notification...');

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

          debugPrint('[FCM] Local notification displayed successfully.');
        } catch (error, stackTrace) {
          debugPrint('[FCM] Foreground message processing failed: $error');
          debugPrintStack(stackTrace: stackTrace);
        }

        debugPrint('========== END FOREGROUND FCM MESSAGE ==========');
      },
      onError: (Object error) {
        debugPrint('[FCM] Foreground message stream error: $error');
      },
    );

    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) async {
        debugPrint('[FCM] App opened by tapping an FCM notification.');

        try {
          if (!await _hasAuthenticatedSession()) {
            debugPrint(
              '[FCM] Notification tap ignored: no authenticated session.',
            );
            pendingNavigation.value = null;
            return;
          }

          final data = _messageToData(message);
          await _saveNotification(data);

          if (await _hasAuthenticatedSession()) {
            _handleNotificationData(data);
          }
        } catch (error, stackTrace) {
          debugPrint('[FCM] Failed to handle notification tap: $error');
          debugPrintStack(stackTrace: stackTrace);
        }
      },
      onError: (Object error) {
        debugPrint('[FCM] Notification-open stream error: $error');
      },
    );

    final initialMessage = await _fcm.getInitialMessage();

    if (initialMessage != null) {
      debugPrint('[FCM] App launched from a notification.');

      if (await _hasAuthenticatedSession()) {
        final data = _messageToData(initialMessage);
        await _saveNotification(data);

        if (await _hasAuthenticatedSession()) {
          _handleNotificationData(data);
        }
      } else {
        pendingNavigation.value = null;
      }
    }

    _initialized = true;
    debugPrint('[FCM] NotificationService initialization complete.');
  }

  Future<String?> getFcmToken() async {
    try {
      debugPrint('[FCM] Requesting current FCM token...');

      final token = await _fcm.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[FCM] Current FCM token is null or empty.');
        return null;
      }

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_fcmTokenStorageKey, token);

      debugPrint('[FCM] Current FCM token retrieved and saved locally.');

      return token;
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to retrieve current FCM token: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  static Future<String?> getSavedFcmToken() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString(_fcmTokenStorageKey);
    } catch (error) {
      debugPrint('[FCM] Failed to read saved FCM token: $error');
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
      debugPrint('[FCM] Failed to check authenticated session: $error');
      return false;
    }
  }

  static Future<void> clearForLogout() async {
    debugPrint('[FCM] Clearing local notification data for logout.');

    pendingNavigation.value = null;
    updateServerUnreadCount(0);
    notifications.value = [];

    try {
      await FlutterLocalNotificationsPlugin().cancelAll();
      await FirebaseMessaging.instance.deleteToken();

      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_fcmTokenStorageKey);
      await preferences.remove(_storageKey);

      debugPrint('[FCM] Local notifications cleared and FCM token deleted.');
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to clear notification data: $error');
      debugPrintStack(stackTrace: stackTrace);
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

  Future<void> _handleNotificationTap(String? payload) async {
    debugPrint('[FCM] Handling local notification tap.');

    if (!await _hasAuthenticatedSession() ||
        payload == null ||
        payload.isEmpty) {
      debugPrint('[FCM] Notification tap ignored: missing session or payload.');
      pendingNavigation.value = null;
      return;
    }

    try {
      final decoded = jsonDecode(payload);

      if (decoded is Map && await _hasAuthenticatedSession()) {
        _handleNotificationData(Map<String, dynamic>.from(decoded));
      } else {
        pendingNavigation.value = null;
      }
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to decode notification payload: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static void _handleNotificationData(Map<String, dynamic> data) {
    debugPrint('========== SAVING PENDING ROUTE ==========');
    debugPrint('Payload keys: ${data.keys.toList()}');

    pendingNavigation.value = data;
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
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to load notification history: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _saveNotification(Map<String, dynamic> data) async {
    if (!await _hasAuthenticatedSession()) {
      debugPrint('[FCM] Skipping local save: no authenticated session.');
      return;
    }

    final messageId = data['messageId']?.toString();

    if (messageId != null &&
        notifications.value.any(
          (item) => item['messageId']?.toString() == messageId,
        )) {
      debugPrint('[FCM] Duplicate notification ignored.');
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

    if (notifications.value.length > 200) {
      notifications.value = notifications.value.take(200).toList();
    }

    await _persistNotifications();
  }

  Future<void> _persistNotifications() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setString(_storageKey, jsonEncode(notifications.value));
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to persist notification history: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // Count for the locally stored FCM history only.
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
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to persist notification changes: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static Future<void> recordBackgroundMessage(RemoteMessage message) async {
    try {
      debugPrint('[FCM] Background handler received a message.');
      debugPrint('[FCM] Background message ID: ${message.messageId ?? "null"}');
      debugPrint(
        '[FCM] Background message contains notification payload: '
        '${message.notification != null}',
      );

      if (!await _hasAuthenticatedSession()) {
        debugPrint(
          '[FCM] Background message ignored: no authenticated session.',
        );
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
        debugPrint('[FCM] Duplicate background message ignored.');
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
      debugPrint('[FCM] Background message saved to local history.');
    } catch (error, stackTrace) {
      debugPrint('[FCM] Failed to process background message: $error');
      debugPrintStack(stackTrace: stackTrace);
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
