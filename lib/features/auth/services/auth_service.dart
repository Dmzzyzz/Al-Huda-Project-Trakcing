import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/network/api_client.dart';
import '../../../models/user_model.dart';

class AuthService {
  AuthService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<UserModel> login(String username, String password) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty || password.isEmpty) {
      throw Exception('Username/email dan password wajib diisi.');
    }

    try {
      final response = await _dio.post(
        ApiEndpoints.login,
        data: {'username': cleanUsername, 'password': password},
      );

      final dynamic body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_message(body, 'Login gagal.'));
      }

      final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(
        body as Map,
      );
      final dynamic rawData = bodyMap['data'];
      if (rawData is! Map) {
        throw Exception('Format data login dari server tidak valid.');
      }

      final Map<String, dynamic> data = Map<String, dynamic>.from(rawData);
      final dynamic rawUser = data['user'];
      if (rawUser is! Map) {
        throw Exception('Data pengguna tidak ditemukan pada respons login.');
      }

      final user = UserModel.fromJson(Map<String, dynamic>.from(rawUser));
      final normalizedRole = user.role.trim().toUpperCase();
      final token = data['token']?.toString().trim() ?? '';

      if (user.id == 0 ||
          normalizedRole.isEmpty) {
        throw Exception('Respons login tidak memuat sesi pengguna yang valid.');
      }

      final isKnownRole = UserRole.values.any(
        (role) => role.value == normalizedRole,
      );
      if (!isKnownRole) {
        throw Exception(
          'Role akun (${user.role}) tidak dikenali oleh aplikasi.',
        );
      }

      await _apiClient.setSession(token: token, role: normalizedRole);
      await _apiClient.saveUser(user);
      return user;
    } on DioException catch (error) {
      throw Exception(_apiClient.parseError(error));
    } catch (error) {
      final msg = error.toString().replaceFirst('Exception: ', '').trim();
      throw Exception(msg.isNotEmpty ? msg : 'Terjadi kesalahan saat login.');
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiEndpoints.logout);
    } catch (_) {
      // Abaikan error jaringan saat logout di perangkat seluler agar sesi lokal tetap terhapus
    } finally {
      await _apiClient.clearSession();
    }
  }

  String _message(dynamic body, String fallback) {
    if (body is Map && body['message'] != null) {
      final message = body['message'].toString().trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }
}
