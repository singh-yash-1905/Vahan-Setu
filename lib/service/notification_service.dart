// ignore_for_file: empty_catches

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

  static const InitializationSettings _initializationSettings =
      InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );

  static final ValueNotifier<List<Map<String, dynamic>>> notifications =
      ValueNotifier([]);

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
      return;
    }

    try {
      await _loadNotifications();
    } catch (error) {}

    try {
      await _fcm.requestPermission(alert: true, badge: true, sound: true);
    } catch (error) {}

    final token = await getFcmToken();

    if (token == null || token.isEmpty) {
    } else {}

    _fcm.onTokenRefresh.listen((newToken) async {
      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString(_fcmTokenStorageKey, newToken);
      } catch (error) {}
    }, onError: (Object error) {});

    try {
      await _localNotifications.initialize(
        settings: _initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          _handleNotificationTap(response.payload);
        },
      );

      await _createNotificationChannel(_localNotifications);
    } catch (error) {}

    // FOREGROUND: Explicitly display an Android local notification.
    FirebaseMessaging.onMessage.listen((message) async {
      try {
        final hasSession = await _hasAuthenticatedSession();

        if (!hasSession) {
          return;
        }

        final data = _buildMessageData(message);

        await _saveNotification(data);

        await _showLocalNotification(plugin: _localNotifications, data: data);
      } catch (error) {}
    }, onError: (Object error) {});

    // BACKGROUND: Called when the user taps an FCM tray notification.
    FirebaseMessaging.onMessageOpenedApp.listen((message) async {
      try {
        if (!await _hasAuthenticatedSession()) {
          pendingNavigation.value = null;
          return;
        }

        final data = _buildMessageData(message);
        await _saveNotification(data);

        if (await _hasAuthenticatedSession()) {
          _handleNotificationData(data);
        }
      } catch (error) {}
    }, onError: (Object error) {});

    // TERMINATED: FCM notification launched the application.
    try {
      final initialMessage = await _fcm.getInitialMessage();

      if (initialMessage != null) {
        if (await _hasAuthenticatedSession()) {
          final data = _buildMessageData(initialMessage);
          await _saveNotification(data);

          if (await _hasAuthenticatedSession()) {
            _handleNotificationData(data);
          }
        } else {
          pendingNavigation.value = null;
        }
      } else {}
    } catch (error) {}

    // TERMINATED: Local notification launched the application.
    try {
      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();

      final launchResponse = launchDetails?.notificationResponse;

      if (launchDetails?.didNotificationLaunchApp == true &&
          launchResponse?.payload != null &&
          launchResponse!.payload!.isNotEmpty) {
        await _handleNotificationTap(launchResponse.payload);
      }
    } catch (error) {}

    _initialized = true;
  }

  Future<String?> getFcmToken() async {
    try {
      final token = await _fcm.getToken();

      if (token == null || token.isEmpty) {
        return null;
      }

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_fcmTokenStorageKey, token);

      return token;
    } catch (error) {
      return null;
    }
  }

  static Future<String?> getSavedFcmToken() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString(_fcmTokenStorageKey);
    } catch (error) {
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
      return false;
    }
  }

  static Future<void> _createNotificationChannel(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    await plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;

    final result = value.toString().trim();

    return result.isEmpty ? null : result;
  }

  static Map<String, dynamic> _buildMessageData(RemoteMessage message) {
    final title =
        _nonEmptyString(message.notification?.title) ??
        _nonEmptyString(message.data['title']) ??
        'Vahan Setu Notification';

    final body =
        _nonEmptyString(message.notification?.body) ??
        _nonEmptyString(message.data['body']) ??
        _nonEmptyString(message.data['message']) ??
        'You have a new notification.';

    return {
      ...message.data,
      'title': title,
      'body': body,
      'messageId':
          message.messageId ?? DateTime.now().microsecondsSinceEpoch.toString(),
    };
  }

  static int _notificationId(Map<String, dynamic> data) {
    final messageId = _nonEmptyString(data['messageId']);

    if (messageId != null) {
      return messageId.hashCode & 0x7fffffff;
    }

    return DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
  }

  static Future<void> _showLocalNotification({
    required FlutterLocalNotificationsPlugin plugin,
    required Map<String, dynamic> data,
  }) async {
    final title = _nonEmptyString(data['title']) ?? 'Vahan Setu Notification';

    final body =
        _nonEmptyString(data['body']) ?? 'You have a new notification.';

    await plugin.show(
      id: _notificationId(data),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  static Future<void> clearForLogout() async {
    pendingNavigation.value = null;
    updateServerUnreadCount(0);
    notifications.value = [];

    try {
      await FlutterLocalNotificationsPlugin().cancelAll();
      await FirebaseMessaging.instance.deleteToken();

      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_fcmTokenStorageKey);
      await preferences.remove(_storageKey);
    } catch (error) {}
  }

  Future<void> _handleNotificationTap(String? payload) async {
    if (!await _hasAuthenticatedSession() ||
        payload == null ||
        payload.isEmpty) {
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
    } catch (error) {}
  }

  static void _handleNotificationData(Map<String, dynamic> data) {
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
    } catch (error) {}
  }

  Future<void> _saveNotification(Map<String, dynamic> data) async {
    if (!await _hasAuthenticatedSession()) {
      return;
    }

    final messageId = data['messageId']?.toString();

    if (messageId != null &&
        messageId.isNotEmpty &&
        notifications.value.any(
          (item) => item['messageId']?.toString() == messageId,
        )) {
      return;
    }

    final entry = <String, dynamic>{
      ...data,
      'messageId': messageId != null && messageId.isNotEmpty
          ? messageId
          : DateTime.now().microsecondsSinceEpoch.toString(),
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
    } catch (error) {}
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
    } catch (error) {}
  }

  @pragma('vm:entry-point')
  static Future<void> recordBackgroundMessage(RemoteMessage message) async {
    try {
      if (!await _hasAuthenticatedSession()) {
        return;
      }

      await _loadBackgroundHistoryIfNeeded();

      if (!await _hasAuthenticatedSession()) return;

      final data = _buildMessageData(message);
      final id = data['messageId'].toString();

      final isDuplicate = notifications.value.any(
        (item) => item['messageId']?.toString() == id,
      );

      if (!isDuplicate) {
        notifications.value = [
          {
            ...data,
            'timestamp': DateTime.now().toIso8601String(),
            'read': false,
          },
          ...notifications.value,
        ];

        if (notifications.value.length > 200) {
          notifications.value = notifications.value.take(200).toList();
        }

        await _persistStaticNotifications();
      } else {}

      if (message.notification == null) {
        final backgroundPlugin = FlutterLocalNotificationsPlugin();

        await backgroundPlugin.initialize(settings: _initializationSettings);

        await _createNotificationChannel(backgroundPlugin);

        await _showLocalNotification(plugin: backgroundPlugin, data: data);
      } else {}
    } catch (error) {}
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
