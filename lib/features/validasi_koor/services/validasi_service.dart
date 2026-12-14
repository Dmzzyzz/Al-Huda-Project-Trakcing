import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class ValidasiService {
  ValidasiService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<void> validate({
    required int jaminanId,
    required String jalurProses,
  }) => _post(ApiEndpoints.koorValidasi, {
    'jaminan_id': jaminanId,
    'jalur_proses': jalurProses,
  }, 'Gagal menyimpan validasi koordinator.');

  Future<void> verifyNonBinding(int jaminanId) => _post(
    ApiEndpoints.verifikasiNonPengikatan,
    {'jaminan_id': jaminanId},
    'Gagal memverifikasi dokumen non-pengikatan.',
  );

  Future<void> _post(
    String endpoint,
    Map<String, dynamic> payload,
    String fallback,
  ) async {
    try {
      final response = await _dio.post(endpoint, data: payload);
      final body = response.data;
      if (_apiClient.isSuccessResponse(body)) return;
      final message = body is Map ? body['message']?.toString() : null;
      throw Exception(message?.trim().isNotEmpty == true ? message : fallback);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }
}
