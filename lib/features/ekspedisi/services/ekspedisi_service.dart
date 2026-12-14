import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../models/ekspedisi_log_model.dart';

class EkspedisiService {
  EkspedisiService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<List<EkspedisiLogModel>> getHistory(int jaminanId) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.ekspedisiList,
        queryParameters: {'jaminan_id': jaminanId},
      );
      final rows = _list(response.data);
      return rows.map(EkspedisiLogModel.fromJson).toList();
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<List<EkspedisiLogModel>> getTasks({
    String? status,
    String? tahap,
  }) async {
    try {
      final query = <String, dynamic>{
        if (status != null && status.isNotEmpty) 'status_pengiriman': status,
        if (tahap != null && tahap.isNotEmpty) 'tahap_ekspedisi': tahap,
      };
      final response = await _dio.get(
        ApiEndpoints.ekspedisiList,
        queryParameters: query.isEmpty ? null : query,
      );
      return _list(response.data).map(EkspedisiLogModel.fromJson).toList();
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<List<Map<String, dynamic>>> getPicList({int? cabangId}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.picList,
        queryParameters: cabangId == null ? null : {'cabang_id': cabangId},
      );
      return _list(response.data);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> create(
    Map<String, dynamic> values, {
    MultipartFile? signature,
    MultipartFile? photo,
  }) async {
    try {
      final hasFile = signature != null || photo != null;
      final response = await _dio.post(
        ApiEndpoints.ekspedisiStore,
        data: hasFile
            ? FormData.fromMap({
                ...values,
                'ttd_pic': ?signature,
                'foto_barang': ?photo,
              })
            : values,
      );
      _ensureSuccess(response.data, 'Gagal menyimpan ekspedisi.');
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> updateStatus(
    int id,
    String status, {
    MultipartFile? signature,
    MultipartFile? photo,
    String? catatanPenerimaan,
  }) async {
    try {
      final values = <String, dynamic>{
        'id': id,
        'status_pengiriman': status,
        if (catatanPenerimaan != null && catatanPenerimaan.isNotEmpty)
          'catatan_penerimaan': catatanPenerimaan,
      };
      final hasFile = signature != null || photo != null;
      final response = await _dio.post(
        ApiEndpoints.ekspedisiUpdateStatus,
        data: hasFile
            ? FormData.fromMap({
                ...values,
                'ttd_pic': ?signature,
                'foto_barang': ?photo,
              })
            : values,
      );
      _ensureSuccess(response.data, 'Gagal memperbarui status ekspedisi.');
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> accept(
    int id, {
    required MultipartFile signature,
    required MultipartFile photo,
    required String receivedPicAt,
    required String pickedUpAt,
    String? catatan,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.ekspedisiAccept,
        data: FormData.fromMap({
          'id': id,
          'received_pic_at': receivedPicAt,
          'picked_up_at': pickedUpAt,
          if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
          'ttd_pic': signature,
          'foto_barang': photo,
        }),
      );
      _ensureSuccess(response.data, 'Gagal mengonfirmasi pengiriman.');
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> reject(int id, {required String catatan}) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.ekspedisiReject,
        data: {'id': id, 'catatan': catatan},
      );
      _ensureSuccess(response.data, 'Gagal mengembalikan dokumen ke cabang.');
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  List<Map<String, dynamic>> _list(dynamic body) {
    _ensureSuccess(body, 'Gagal memuat riwayat ekspedisi.');
    final data = (body as Map<String, dynamic>)['data'];
    if (data is! List) {
      throw Exception('Format riwayat ekspedisi dari server tidak valid.');
    }
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  void _ensureSuccess(dynamic body, String fallback) {
    if (_apiClient.isSuccessResponse(body)) return;
    final message = body is Map ? body['message']?.toString() : null;
    throw Exception(message?.trim().isNotEmpty == true ? message : fallback);
  }
}
