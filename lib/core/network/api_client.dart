import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_model.dart';
import '../config/server_settings.dart';
import '../constants/api_endpoints.dart';

class ApiClient {
  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Ikuti perubahan alamat server saat pengguna mengubahnya di pengaturan.
    ServerSettings.instance.addListener(_applyBaseUrl);

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Kirim token sesi pada setiap request (auth backend memvalidasi
          // token ini untuk mengenali user & role). X-Auth-Token disertakan
          // sebagai fallback untuk server/proxy yang membuang header
          // Authorization (umum pada Android ke server LAN).
          final token = _authToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.headers['X-Auth-Token'] = token;
          } else if (options.headers.containsKey('X-Auth-Token') || options.headers.containsKey('x-auth-token')) {
            // Fallback jika tidak ada token di interceptor (misalnya dari proxy)
            final fallback = options.headers['X-Auth-Token'] ?? options.headers['x-auth-token'];
            if (fallback != null) {
              options.headers['Authorization'] = 'Bearer $fallback';
            }
          }
          // Jika mengirim FormData, biarkan Dio/browser mengatur Content-Type multipart/form-data otomatis.
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
          }

          return handler.next(options);
        },
        onError: (DioException error, handler) {
          // Sesi kadaluarsa/ditolak (token 12 jam berakhir): hapus sesi lokal
          // agar aplikasi kembali ke halaman login pada refresh berikutnya.
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.contains('auth/login.php')) {
            _authToken = null;
            _userRole = null;
            SharedPreferences.getInstance().then((prefs) {
              prefs.remove('auth_token');
              prefs.remove('auth_role');
              prefs.remove('auth_user');
            });
          }
          return handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._internal();
  late final Dio dio;
  String? _authToken;
  String? _userRole;

  void _applyBaseUrl() {
    dio.options.baseUrl = ApiEndpoints.baseUrl;
  }

  String? get authToken => _authToken;
  String? get userRole => _userRole;

  Future<void> initializeSession() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString('auth_token');
    _userRole = prefs.getString('auth_role');
  }

  Future<void> setSession({String? token, String? role}) async {
    _authToken = token;
    _userRole = role;
    final prefs = await SharedPreferences.getInstance();
    if (token != null) {
      await prefs.setString('auth_token', token);
    } else {
      await prefs.remove('auth_token');
    }
    if (role != null) {
      await prefs.setString('auth_role', role);
    } else {
      await prefs.remove('auth_role');
    }
  }

  Future<void> clearSession() async {
    _authToken = null;
    _userRole = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_role');
    await prefs.remove('auth_user');
  }

  Future<void> saveUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_user', jsonEncode(user.toJson()));
  }

  Future<UserModel?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('auth_user');
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Mengecek apakah payload respons dari API PHP bertipe Map dengan success == true
  bool isSuccessResponse(dynamic data) {
    return data is Map<String, dynamic> && data['success'] == true;
  }

  String parseError(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final responseData = error.response?.data;

      if (responseData is Map && responseData['message'] != null) {
        return responseData['message'].toString();
      }

      if (statusCode == 401) {
        return 'Sesi berakhir atau belum login. Silakan login kembali.';
      }
      if (statusCode == 403) {
        return 'Anda tidak memiliki hak akses untuk melakukan aksi ini.';
      }
      if (statusCode == 404) {
        return 'Endpoint API tidak ditemukan di server.';
      }
      if (statusCode != null && statusCode >= 500) {
        return 'Terjadi kesalahan pada server database/API ($statusCode).';
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Koneksi ke server melebihi batas waktu.';
        case DioExceptionType.connectionError:
          return 'Tidak dapat terhubung ke server (${error.requestOptions.uri.host}). '
              'Pastikan Apache/MySQL aktif dan alamat server benar.';
        case DioExceptionType.badCertificate:
          return 'Sertifikat keamanan server tidak valid.';
        case DioExceptionType.cancel:
          return 'Permintaan data dibatalkan.';
        default:
          return error.message ?? 'Terjadi kesalahan jaringan.';
      }
    }

    if (error is Exception) {
      return error.toString().replaceFirst('Exception: ', '');
    }

    return 'Terjadi kesalahan tidak terduga.';
  }
}
