import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_constants.dart';

class CustomHttpClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      // 1. Read the current access token.
      final token = await _storage.read(key: 'auth_token');

      // 2. Inject default headers.
      request.headers['Content-Type'] ??= 'application/json';
      request.headers['Accept'] ??= 'application/json';

      // 3. Inject Authorization header if a token exists.
      if (token != null &&
          token.isNotEmpty &&
          !request.headers.containsKey('Authorization')) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // 4. Log safe request diagnostics without exposing credentials.

      // 5. Clone the request before sending so it can be retried.
      final requestCopy = _copyRequest(request);

      // 6. Send the initial request.
      final response = await _inner.send(request);

      // 7. Avoid refresh loops on authentication endpoints.
      final isRefreshEndpoint = request.url.path.contains('/auth/refresh');
      final isLoginEndpoint = request.url.path.contains('/auth/login');

      if (response.statusCode == 401 &&
          !isRefreshEndpoint &&
          !isLoginEndpoint) {
        final newAccessToken = await _performTokenRefresh();

        if (newAccessToken != null) {
          requestCopy.headers['Authorization'] = 'Bearer $newAccessToken';

          final retryResponse = await _inner.send(requestCopy);

          return retryResponse;
        }
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Calls POST /auth/refresh to exchange the refresh token.
  Future<String?> _performTokenRefresh() async {
    try {
      final storedRefreshToken = await _storage.read(key: 'refresh_token');

      if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
        return null;
      }

      final url = Uri.parse('${ApiConstants.productionUrl}/auth/refresh')
          .replace(queryParameters: {'refresh_token': storedRefreshToken});

      final refreshResponse = await _inner.post(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (refreshResponse.statusCode == 200) {
        final decodedResponse = jsonDecode(refreshResponse.body);

        if (decodedResponse is! Map<String, dynamic>) {
          return null;
        }

        // Support both top-level and enveloped response formats.
        final dynamic data = decodedResponse['data'];
        final Map<String, dynamic> responseData = data is Map<String, dynamic>
            ? data
            : decodedResponse;

        final dynamic accessTokenValue = responseData['access_token'];
        final dynamic refreshTokenValue = responseData['refresh_token'];

        final String? newAccessToken = accessTokenValue is String
            ? accessTokenValue
            : null;

        final String? newRefreshToken = refreshTokenValue is String
            ? refreshTokenValue
            : null;

        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          await _storage.write(key: 'auth_token', value: newAccessToken);

          if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
            await _storage.write(key: 'refresh_token', value: newRefreshToken);
          }

          return newAccessToken;
        }

        return null;
      }

      // Preserve credentials on server errors and transient failures.
      // Do not clear the session merely because refresh failed.

      // Clear stored credentials only when the backend explicitly
      // rejects the refresh token as unauthorized.
      if (refreshResponse.statusCode == 401) {
        await _storage.delete(key: 'auth_token');
        await _storage.delete(key: 'refresh_token');
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Helper method to duplicate an http.BaseRequest.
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

    // Fallback for other BaseRequest implementations.
    final copy = http.Request(request.method, request.url);
    copy.headers.addAll(request.headers);
    return copy;
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
