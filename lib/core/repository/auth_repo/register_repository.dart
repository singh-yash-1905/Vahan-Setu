import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:vahan_setu/core/network/api_constants.dart';
import 'package:vahan_setu/core/network/custom_http_client.dart';
import 'package:vahan_setu/features/auth/data/user_model.dart';

class AuthRepository {
  final CustomHttpClient _httpClient;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthRepository(this._httpClient);

  Future<void> register({
    required String accessCode,
    required String email,
    required String name,
    required String password,
    required String phone,
    required String role,
  }) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/auth/register');

    final body = {
      "access_code": accessCode,
      "email": email,
      "name": name,
      "password": password,
      "phone": phone,
      "role": role,
    };

    try {
      final response = await _httpClient.post(url, body: jsonEncode(body));
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (responseData['success'] == false) {
          throw Exception(responseData['message'] ?? 'Registration failed');
        }
        return;
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: ${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ?? 'Failed to register: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> login({required String email, required String password}) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/auth/login');

    try {
      // Bypass _httpClient for login to send strictly as Form-Url-Encoded
      // FastAPI OAuth2 requires the key to be exactly "username"
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json',
        },
        body: {"username": email, "password": password},
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData['success'] == true) {
          final String accessToken = responseData['data']['access_token'];
          final String refreshToken = responseData['data']['refresh_token'];

          // Save tokens securely
          await _storage.write(key: 'auth_token', value: accessToken);
          await _storage.write(key: 'refresh_token', value: refreshToken);

          return;
        } else {
          throw Exception(responseData['message'] ?? 'Login failed');
        }
      }

      if (response.statusCode == 401 || response.statusCode == 404) {
        throw Exception(responseData['message'] ?? 'Invalid credentials');
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: ${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ?? 'Failed to login: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> refreshToken() async {
    try {
      // Get saved refresh token
      final storedRefreshToken = await _storage.read(key: 'refresh_token');

      if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
        throw Exception('No refresh token available. Please log in again.');
      }

      // Send refresh token as query parameter
      final url = Uri.parse(
        '${ApiConstants.productionUrl}/auth/refresh?refresh_token=$storedRefreshToken',
      );

      final response = await _httpClient.post(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (responseData['success'] == true) {
          final String newAccessToken = responseData['data']['access_token'];
          final String newRefreshToken = responseData['data']['refresh_token'];

          // Update stored tokens
          await _storage.write(key: 'auth_token', value: newAccessToken);
          await _storage.write(key: 'refresh_token', value: newRefreshToken);

          return;
        } else {
          throw Exception(responseData['message'] ?? 'Token refresh failed');
        }
      }

      if (response.statusCode == 401) {
        throw Exception(
          responseData['message'] ?? 'Unauthorized: Please log in again.',
        );
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: ${responseData['detail'] ?? 'Invalid refresh token format'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to refresh token: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<UserModel> getCurrentUser() async {
    final url = Uri.parse('${ApiConstants.productionUrl}/auth/me');

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = responseData['data'] ?? responseData;
        return UserModel.fromJson(data as Map<String, dynamic>);
      }

      if (response.statusCode == 401) {
        throw Exception(
          responseData['message'] ?? 'Unauthorized: Please log in again.',
        );
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: ${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch user profile: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> logout() async {
    final url = Uri.parse('${ApiConstants.productionUrl}/auth/logout');

    try {
      // 1. Invalidate the session on the server first
      await _httpClient.post(url, body: {});
    } catch (_) {
      // Catch network errors so they don't block the local logout process
    } finally {
      // 2. Always clear local tokens so the user is logged out of the app,
      // even if the server request fails (e.g., due to no internet).
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'refresh_token');
    }
  }

  // Maps to POST /api/v1/auth/change-password
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/auth/change-password');
    final body = {"old_password": oldPassword, "new_password": newPassword};

    try {
      final response = await _httpClient.post(url, body: jsonEncode(body));
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return; // Success
      } else if (response.statusCode == 422) {
        // Validation Error
        throw Exception(
          'Validation Error: ${responseData['detail'] ?? 'Invalid input'}',
        );
      } else {
        throw Exception(
          responseData['message'] ??
              'Failed to change password: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<UserModel> getUserById(int userId) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/users/$userId');

    try {
      final response = await _httpClient.get(url);

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = responseData['data'] ?? responseData;

        if (data is! Map<String, dynamic>) {
          throw Exception('Invalid user response format.');
        }

        return UserModel.fromJson(data);
      }

      if (response.statusCode == 401) {
        throw Exception(
          responseData['message'] ?? 'Unauthorized. Please log in again.',
        );
      }

      if (response.statusCode == 404) {
        throw Exception(
          responseData['message'] ?? 'User with ID $userId was not found.',
        );
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch user details: '
                '${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> addDeviceToken(String deviceToken) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/users/device-token');

    final body = {
      'device_token': deviceToken,
      'platform': Platform.isIOS ? 'ios' : 'android',
    };

    try {
      final response = await _httpClient.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return;
      }

      String message =
          'Failed to register device token: ${response.statusCode}';

      if (response.body.isNotEmpty) {
        try {
          final responseData = jsonDecode(response.body);

          if (responseData is Map) {
            message =
                responseData['detail']?.toString() ??
                responseData['message']?.toString() ??
                message;
          }
        } catch (_) {
          // Keep the status-based message for non-JSON responses.
        }
      }

      throw Exception(message);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> removeDeviceToken(String deviceToken) async {
    final url = Uri.parse('${ApiConstants.productionUrl}/users/device-token');

    final body = {'device_token': deviceToken};

    try {
      final response = await _httpClient.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      String message = 'Failed to remove device token: ${response.statusCode}';

      if (response.body.isNotEmpty) {
        try {
          final responseData = jsonDecode(response.body);

          if (responseData is Map) {
            message =
                responseData['detail']?.toString() ??
                responseData['message']?.toString() ??
                message;
          }
        } catch (_) {
          // Keep the status-based message for non-JSON responses.
        }
      }

      throw Exception(message);
    } catch (_) {
      rethrow;
    }
  }
}
