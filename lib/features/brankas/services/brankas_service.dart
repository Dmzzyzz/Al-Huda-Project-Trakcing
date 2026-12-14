import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../models/jaminan_model.dart';

class BrankasService {
  BrankasService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<List<JaminanModel>> getReadyAndArchived() async {
    try {
      final response = await _dio.get(ApiEndpoints.brankasList);
      final body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_message(body, 'Gagal memuat daftar brankas.'));
      }
      final data = (body as Map<String, dynamic>)['data'];
      if (data is! List) {
        throw Exception('Format daftar brankas dari server tidak valid.');
      }
      return data
          .map(
            (item) =>
                JaminanModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> store(int jaminanId) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.brankasSimpan,
        data: {'jaminan_id': jaminanId},
      );
      if (_apiClient.isSuccessResponse(response.data)) return;
      throw Exception(_message(response.data, 'Gagal menyimpan ke brankas.'));
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  String _message(dynamic body, String fallback) =>
      body is Map && body['message'] != null
      ? body['message'].toString()
      : fallback;
}
