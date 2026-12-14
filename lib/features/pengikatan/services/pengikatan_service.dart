import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class PengikatanService {
  PengikatanService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<List<Map<String, dynamic>>> monitoring() async {
    try {
      final response = await _dio.get(ApiEndpoints.pengikatanMonitoring);
      final data = _successData(response.data);
      if (data is! List) {
        throw Exception(
          'Format monitoring pengikatan dari server tidak valid.',
        );
      }
      return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<int> create(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.pengikatanStore,
        data: payload,
      );
      final data = _successData(response.data);
      if (data is! Map) {
        throw Exception('Respons simpan pengikatan dari server tidak valid.');
      }
      final result = Map<String, dynamic>.from(data);
      final id = int.tryParse('${result['id']}');
      if (id == null) {
        throw Exception('Respons simpan pengikatan tidak memuat ID.');
      }
      return id;
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> savePayment(
    Map<String, dynamic> payload, {
    MultipartFile? proof,
  }) => _post(
    ApiEndpoints.pembayaranStore,
    proof == null
        ? payload
        : FormData.fromMap({...payload, 'bukti_bayar': proof}),
    'Gagal menyimpan pembayaran.',
  );

  Future<void> updateAkta(Map<String, dynamic> payload) => _post(
    ApiEndpoints.cekAktaDanProsesJadi,
    payload,
    'Gagal memperbarui cek akta.',
  );

  Future<void> _post(String endpoint, dynamic payload, String fallback) async {
    try {
      final response = await _dio.post(endpoint, data: payload);
      _successData(response.data, fallback: fallback);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  dynamic _successData(dynamic body, {String fallback = 'Permintaan gagal.'}) {
    if (!_apiClient.isSuccessResponse(body)) {
      final message = body is Map ? body['message']?.toString() : null;
      throw Exception(message?.trim().isNotEmpty == true ? message : fallback);
    }
    return (body as Map<String, dynamic>)['data'];
  }
}
