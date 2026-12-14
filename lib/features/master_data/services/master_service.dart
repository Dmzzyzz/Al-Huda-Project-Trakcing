import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class MasterService {
  MasterService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<List<Map<String, dynamic>>> getList(String resource) async {
    try {
      final response = await _dio.get(_endpoint(resource));
      final body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_message(body, 'Gagal memuat data master.'));
      }
      final data = (body as Map<String, dynamic>)['data'];
      if (data is! List) {
        throw Exception('Format daftar master dari server tidak valid.');
      }
      return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<Map<String, dynamic>> getKantorPusat() async {
    try {
      final response = await _dio.get(ApiEndpoints.kantorPusat);
      final body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_message(body, 'Gagal memuat kantor pusat.'));
      }
      final data = (body as Map<String, dynamic>)['data'];
      if (data is! Map) {
        return <String, dynamic>{};
      }
      return Map<String, dynamic>.from(data);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> saveKantorPusat(Map<String, dynamic> values) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.kantorPusat,
        data: values,
      );
      if (!_apiClient.isSuccessResponse(response.data)) {
        throw Exception(
          _message(response.data, 'Gagal menyimpan kantor pusat.'),
        );
      }
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> save(String resource, Map<String, dynamic> values) async {
    try {
      final response = await _dio.post(_endpoint(resource), data: values);
      if (!_apiClient.isSuccessResponse(response.data)) {
        throw Exception(
          _message(response.data, 'Gagal menyimpan data master.'),
        );
      }
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> delete(String resource, int id) async {
    try {
      final response = await _dio.delete(
        _endpoint(resource),
        queryParameters: {'id': id},
      );
      if (!_apiClient.isSuccessResponse(response.data)) {
        throw Exception(
          _message(response.data, 'Gagal menghapus data master.'),
        );
      }
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  String _endpoint(String resource) => switch (resource) {
    'cabang' => ApiEndpoints.cabangList,
    'notaris' => ApiEndpoints.notarisList,
    'users' => ApiEndpoints.usersList,
    'jenis' => ApiEndpoints.jenisPengikatanList,
    _ => throw ArgumentError.value(
      resource,
      'resource',
      'Master tidak dikenal',
    ),
  };

  String _message(dynamic body, String fallback) {
    if (body is Map && body['message'] != null) {
      final message = body['message'].toString().trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }
}
