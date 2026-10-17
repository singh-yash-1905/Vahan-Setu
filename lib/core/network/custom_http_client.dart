import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_constants.dart';

class CustomHttpClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // 1. Read the current access token
    final token = await _storage.read(key: 'auth_token');

    // 2. Inject default headers
    request.headers['Content-Type'] ??= 'application/json';
    request.headers['Accept'] ??= 'application/json';

    // 3. Inject Authorization header if token exists
    if (token != null && !request.headers.containsKey('Authorization')) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    // 4. Clone the request BEFORE sending so we can retry it if it fails
    final requestCopy = _copyRequest(request);

    // 5. Send the initial request
    final response = await _inner.send(request);

    // 6. Check for 401 Unauthorized and ensure we don't infinitely loop on auth routes
    final isRefreshEndpoint = request.url.path.contains('/auth/refresh');
    final isLoginEndpoint = request.url.path.contains('/auth/login');

    if (response.statusCode == 401 && !isRefreshEndpoint && !isLoginEndpoint) {
      final newAccessToken = await _performTokenRefresh();

      if (newAccessToken != null) {
        // Update the cloned request with the new token and retry transparently
        requestCopy.headers['Authorization'] = 'Bearer $newAccessToken';
        return _inner.send(requestCopy);
      }
    }

    return response;
  }

  /// Calls POST /auth/refresh to exchange the refresh_token for a new access_token
  Future<String?> _performTokenRefresh() async {
    try {
      final storedRefreshToken = await _storage.read(key: 'refresh_token');

      if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
        return null;
      }

      final url = Uri.parse(
        '${ApiConstants.ngrokUrl}/auth/refresh?refresh_token=$storedRefreshToken',
      );

      final refreshResponse = await _inner.post(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (refreshResponse.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(
          refreshResponse.body,
        );

        final String? newAccessToken = responseData['access_token'];
        final String? newRefreshToken = responseData['refresh_token'];

        if (newAccessToken != null) {
          await _storage.write(key: 'auth_token', value: newAccessToken);

          if (newRefreshToken != null) {
            await _storage.write(key: 'refresh_token', value: newRefreshToken);
          }

          return newAccessToken;
        }
      }

      // If the refresh token itself is expired or invalid, clear the session.
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'refresh_token');
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Helper method to safely duplicate an http.BaseRequest
  http.BaseRequest _copyRequest(http.BaseRequest request) {
    if (request is http.Request) {
      return http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..encoding = request.encoding
        ..bodyBytes = request.bodyBytes;
    } else if (request is http.MultipartRequest) {
      return http.MultipartRequest(request.method, request.url)
        ..headers.addAll(request.headers)
        ..fields.addAll(request.fields)
        ..files.addAll(request.files);
    }

    // Fallback for any standard BaseRequest
    final copy = http.Request(request.method, request.url);
    copy.headers.addAll(request.headers);
    return copy;
  }
}
