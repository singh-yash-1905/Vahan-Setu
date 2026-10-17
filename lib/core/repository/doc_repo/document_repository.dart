import 'dart:convert';

import 'package:vahan_setu/core/network/api_constants.dart';
import 'package:vahan_setu/core/network/custom_http_client.dart';
import 'package:vahan_setu/features/documents/data/document_model.dart';

class DocumentRepository {
  final CustomHttpClient _httpClient;

  DocumentRepository(this._httpClient);

  // GET /api/v1/documents/expiring-soon
  Future<List<DocumentModel>> getExpiringSoonDocuments({int days = 30}) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/documents/expiring-soon',
    ).replace(queryParameters: {'days': days.toString()});

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List<dynamic> data = responseData['data'] ?? responseData;

        return data
            .map((json) => DocumentModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch documents: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // GET /api/v1/documents/expired
  Future<List<DocumentModel>> getExpiredDocuments() async {
    final url = Uri.parse('${ApiConstants.productionUrl}/documents/expired');

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List<dynamic> data = responseData['data'] ?? responseData;

        return data
            .map((json) => DocumentModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch expired documents: '
                '${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // GET /api/v1/documents/reupload-requests
  Future<List<DocumentModel>> getReuploadRequests() async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/documents/reupload-requests',
    );

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List<dynamic> data = responseData['data'] ?? responseData;

        return data
            .map((json) => DocumentModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch reupload requests: '
                '${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // POST /api/v1/documents/{document_id}/allow-reupload
  Future<void> allowReupload(int documentId) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/documents/$documentId/allow-reupload',
    );

    try {
      final response = await _httpClient.post(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return;
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to allow reupload: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // POST /api/v1/documents/{document_id}/reject-reupload
  Future<void> rejectReupload(int documentId) async {
    final url = Uri.parse(
      '${ApiConstants.productionUrl}/documents/$documentId/reject-reupload',
    );

    try {
      final response = await _httpClient.post(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return;
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to reject reupload: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // GET /api/v1/documents/file/{filename}
  Future<String> getDocumentFile(String filename, {String? token}) async {
    var url = Uri.parse(
      '${ApiConstants.productionUrl}/documents/file/$filename',
    );

    if (token != null && token.isNotEmpty) {
      url = url.replace(queryParameters: {'token': token});
    }

    try {
      final response = await _httpClient.get(url);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Swagger shows it returns a JSON string value
        return (responseData['data'] ?? responseData).toString();
      }

      if (response.statusCode == 422) {
        throw Exception(
          'Validation Error: '
          '${responseData['detail'] ?? 'Unprocessable Entity'}',
        );
      }

      throw Exception(
        responseData['message'] ??
            'Failed to fetch document file: ${response.statusCode}',
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
