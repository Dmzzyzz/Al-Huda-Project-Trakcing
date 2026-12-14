import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../models/jaminan_model.dart';

class JaminanService {
  JaminanService({Dio? dio, ApiClient? apiClient})
    : _dio = dio ?? ApiClient.instance.dio,
      _apiClient = apiClient ?? ApiClient.instance;

  final Dio _dio;
  final ApiClient _apiClient;

  Future<List<JaminanModel>> getAllJaminan({
    String? statusDokumen,
    String? jalurProses,
    String? search,
  }) async {
    try {
      final Map<String, dynamic> queryParams = {};

      if (statusDokumen != null && statusDokumen.trim().isNotEmpty) {
        queryParams['status_dokumen'] = statusDokumen.trim();
      }
      if (jalurProses != null && jalurProses.trim().isNotEmpty) {
        queryParams['jalur_proses'] = jalurProses.trim();
      }
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      final response = await _dio.get(
        ApiEndpoints.jaminanList,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(body);
        final dynamic rawList = bodyMap['data'];

        if (rawList is! List) {
          throw Exception('Format daftar jaminan dari server tidak valid.');
        }
        return rawList
            .whereType<Map>()
            .map(
              (item) => JaminanModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }

      throw Exception(_extractMessage(body, 'Gagal memuat data jaminan.'));
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Cari data pembiayaan di Apk Pby untuk ditampilkan pada popup registrasi.
  Future<List<Map<String, dynamic>>> searchPby(String query) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.apkPbyList,
        queryParameters: query.trim().isEmpty ? null : {'search': query.trim()},
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final dynamic rawList = body['data'];
        if (rawList is! List) {
          throw Exception('Format daftar Apk Pby dari server tidak valid.');
        }
        return rawList
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(_extractMessage(body, 'Gagal memuat data Apk Pby.'));
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Menarik data pembiayaan/anggota dari Apk Pby berdasarkan no. akad.
  ///
  /// Endpoint backend saat ini dapat merespons 503 selama integrasi Apk Pby
  /// belum dikonfigurasi; pemanggil wajib menampilkan pesan error tersebut.
  Future<Map<String, dynamic>> lookupPby(String noAkad) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.apkPbyLookup,
        queryParameters: {'no_akad': noAkad.trim()},
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final dynamic data = (body as Map<String, dynamic>)['data'];
        if (data is! Map) {
          throw Exception('Format data Apk Pby dari server tidak valid.');
        }
        return Map<String, dynamic>.from(data);
      }

      throw Exception(
        _extractMessage(body, 'Data pembiayaan Apk Pby tidak ditemukan.'),
      );
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  Future<JaminanModel> createJaminan(JaminanModel jaminan) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.jaminanStore,
        data: jaminan.toCreateJson(),
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(body);
        final dynamic rawData = bodyMap['data'];

        if (rawData is Map) {
          return JaminanModel.fromJson(Map<String, dynamic>.from(rawData));
        }

        throw Exception('Respons simpan jaminan tidak memuat data hasil.');
      }

      throw Exception(_extractMessage(body, 'Gagal menyimpan data jaminan.'));
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Mengajukan data milik Marketing (DRAFT/REVISI -> DIAJUKAN).
  Future<void> ajukanJaminan(int id) => _postAction(
    ApiEndpoints.jaminanAjukan,
    {'id': id},
    'Gagal mengajukan jaminan.',
  );

  /// Mengubah data dokumen jaminan.
  Future<JaminanModel> updateJaminan(JaminanModel jaminan) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.jaminanUpdate,
        data: jaminan.toUpdateJson(),
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(body);
        final dynamic rawData = bodyMap['data'];
        if (rawData is Map) {
          return JaminanModel.fromJson(Map<String, dynamic>.from(rawData));
        }
        throw Exception('Respons ubah jaminan tidak memuat data hasil.');
      }

      throw Exception(_extractMessage(body, 'Gagal mengubah data jaminan.'));
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Mengubah status pengiriman/dokumen jaminan (khusus Admin Pusat).
  Future<JaminanModel> updateStatusDokumen(
    int id,
    String statusDokumen, {
    String? catatan,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.jaminanUpdateStatus,
        data: {
          'id': id,
          'status_dokumen': statusDokumen,
          if (catatan != null && catatan.trim().isNotEmpty)
            'catatan': catatan.trim(),
        },
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(body);
        final dynamic rawData = bodyMap['data'];
        if (rawData is Map) {
          return JaminanModel.fromJson(Map<String, dynamic>.from(rawData));
        }
        throw Exception('Respons ubah status dokumen tidak memuat data hasil.');
      }

      throw Exception(
        _extractMessage(body, 'Gagal mengubah status dokumen.'),
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Mengubah status pembiayaan (khusus Admin Pusat). Perubahan dicatat pada
  /// audit log server (jaminan_status_logs).
  Future<JaminanModel> updateStatusAkad(
    int id,
    String statusAkad, {
    String? catatan,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.jaminanUpdateStatus,
        data: {
          'id': id,
          'status_akad': statusAkad,
          if (catatan != null && catatan.trim().isNotEmpty)
            'catatan': catatan.trim(),
        },
      );

      final dynamic body = response.data;
      if (_apiClient.isSuccessResponse(body)) {
        final Map<String, dynamic> bodyMap = Map<String, dynamic>.from(body);
        final dynamic rawData = bodyMap['data'];
        if (rawData is Map) {
          return JaminanModel.fromJson(Map<String, dynamic>.from(rawData));
        }
        throw Exception('Respons ubah status tidak memuat data hasil.');
      }

      throw Exception(
        _extractMessage(body, 'Gagal mengubah status pembiayaan.'),
      );
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  /// Validasi berkas oleh Teller (DIAJUKAN -> DITERIMA_CABANG).
  Future<void> validasiJaminan(int id) => _postAction(
    ApiEndpoints.jaminanValidasi,
    {'id': id},
    'Gagal memvalidasi berkas jaminan.',
  );

  /// Kembalikan berkas ke Marketing untuk revisi.
  Future<void> revisiJaminan(int id, String catatanRevisi) => _postAction(
    ApiEndpoints.jaminanRevisi,
    {'id': id, 'catatan_revisi': catatanRevisi},
    'Gagal mengembalikan berkas untuk revisi.',
  );

  Future<void> _postAction(
    String url,
    Map<String, dynamic> payload,
    String fallback,
  ) async {
    try {
      final response = await _dio.post(url, data: payload);
      final dynamic body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_extractMessage(body, fallback));
      }
    } catch (e) {
      throw Exception(_apiClient.parseError(e));
    }
  }

  Future<Map<String, dynamic>> getDetail(int id) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.jaminanDetail,
        queryParameters: {'id': id},
      );
      final dynamic body = response.data;
      if (!_apiClient.isSuccessResponse(body)) {
        throw Exception(_extractMessage(body, 'Gagal memuat detail jaminan.'));
      }

      final dynamic data = (body as Map<String, dynamic>)['data'];
      if (data is! Map) {
        throw Exception('Format detail jaminan dari server tidak valid.');
      }
      return Map<String, dynamic>.from(data);
    } catch (error) {
      throw Exception(_apiClient.parseError(error));
    }
  }

  String _extractMessage(dynamic body, String fallback) {
    if (body is Map && body['message'] != null) {
      final msg = body['message'].toString().trim();
      if (msg.isNotEmpty) return msg;
    }
    return fallback;
  }
}
