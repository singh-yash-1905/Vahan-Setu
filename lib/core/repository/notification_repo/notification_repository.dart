import 'dart:convert';

import 'package:vahan_setu/core/network/api_constants.dart';
import 'package:vahan_setu/core/network/custom_http_client.dart';
import 'package:vahan_setu/features/notifications/data/notification_model.dart';

class NotificationRepository {
  final CustomHttpClient _httpClient;

  NotificationRepository(this._httpClient);

  Future<ComplianceScanResponseModel> triggerComplianceScan({
    int days = 7,
  }) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/admin/notifications/compliance-scan',
    ).replace(queryParameters: {'days': days.toString()});

    try {
      final response = await _httpClient.post(url, body: {});
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData is Map && responseData.containsKey('success')) {
          if (responseData['success'] == true) {
            return ComplianceScanResponseModel.fromJson(
              responseData['data'] as Map<String, dynamic>,
            );
          }
          throw Exception(
            responseData['message'] ?? 'Failed to trigger compliance scan',
          );
        }
        return ComplianceScanResponseModel.fromJson(
          responseData as Map<String, dynamic>,
        );
      }

      if (response.statusCode == 422) {
        throw Exception('Validation Error: ${responseData['detail']}');
      }

      throw Exception(
        responseData['message'] ??
            'Failed to trigger compliance scan: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<NotificationInboxModel> getNotifications({
    bool unreadOnly = false,
    int skip = 0,
    int limit = 50,
  }) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/notifications')
        .replace(
          queryParameters: {
            'unread_only': unreadOnly.toString(),
            'skip': skip.toString(),
            'limit': limit.toString(),
          },
        );

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData is Map && responseData.containsKey('success')) {
          if (responseData['success'] == true) {
            return NotificationInboxModel.fromJson(
              responseData['data'] as Map<String, dynamic>,
            );
          }
          throw Exception(
            responseData['message'] ?? 'Failed to fetch notifications',
          );
        }
        return NotificationInboxModel.fromJson(
          responseData as Map<String, dynamic>,
        );
      }

      if (response.statusCode == 422) {
        throw Exception('Validation Error: ${responseData['detail']}');
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch notifications: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<NotificationModel> markAsRead(int notificationId) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/notifications/$notificationId/read',
    );

    try {
      final response = await _httpClient.patch(url, body: {});
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData is Map && responseData.containsKey('success')) {
          if (responseData['success'] == true) {
            return NotificationModel.fromJson(
              responseData['data'] as Map<String, dynamic>,
            );
          }
          throw Exception(responseData['message'] ?? 'Failed to mark as read');
        }
        return NotificationModel.fromJson(responseData as Map<String, dynamic>);
      }

      if (response.statusCode == 422) {
        throw Exception('Validation Error: ${responseData['detail']}');
      }

      throw Exception(
        responseData['message'] ??
            'Failed to mark notification as read: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<String> markAllAsRead() async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/notifications/read-all',
    );

    try {
      final response = await _httpClient.post(url, body: {});
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData is Map && responseData.containsKey('success')) {
          return responseData['message'] ?? 'All notifications marked as read';
        }
        return responseData.toString();
      }

      // Included for consistency, even if Swagger only showed 200
      if (response.statusCode == 422) {
        throw Exception('Validation Error: ${responseData['detail']}');
      }

      throw Exception(
        responseData['message'] ??
            'Failed to mark all as read: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<String> deleteNotification(int notificationId) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/notifications/$notificationId',
    );

    try {
      final response = await _httpClient.delete(url);

      // Handle 204 No Content gracefully just in case your backend uses it for DELETE
      if (response.statusCode == 204) {
        return 'Notification deleted';
      }

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData is Map && responseData.containsKey('success')) {
          return responseData['message'] ?? 'Notification deleted';
        }
        return responseData.toString();
      }

      if (response.statusCode == 422) {
        throw Exception('Validation Error: ${responseData['detail']}');
      }

      throw Exception(
        responseData['message'] ??
            'Failed to delete notification: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
