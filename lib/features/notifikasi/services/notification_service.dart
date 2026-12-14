import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../models/notification_model.dart';

class NotificationService {
  NotificationService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<({List<NotificationModel> items, int unread})> getNotifications({
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.notifikasiList,
        queryParameters: unreadOnly ? {'unread_only': 1} : null,
      );
      final body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_message(body, 'Gagal memuat notifikasi.'));
      }
      final data = (body as Map<String, dynamic>)['data'];
      final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      final rawItems = map['items'];
      final items = rawItems is List
          ? rawItems
                .map((item) => NotificationModel.fromJson(Map<String, dynamic>.from(item as Map)))
                .toList()
          : <NotificationModel>[];
      final unread = int.tryParse('${map['unread']}') ?? 0;
      return (items: items, unread: unread);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> markRead(int id) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.notifikasiRead,
        data: {'id': id},
      );
      if (!_apiClient.isSuccessResponse(response.data)) {
        throw Exception(_message(response.data, 'Gagal menandai notifikasi.'));
      }
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  Future<void> markAllRead() async {
    try {
      final response = await _dio.post(
        ApiEndpoints.notifikasiRead,
        data: {'all': true},
      );
      if (!_apiClient.isSuccessResponse(response.data)) {
        throw Exception(_message(response.data, 'Gagal menandai notifikasi.'));
      }
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  String _message(dynamic body, String fallback) {
    final message = body is Map ? body['message']?.toString() : null;
    return message != null && message.trim().isNotEmpty ? message : fallback;
  }
}
