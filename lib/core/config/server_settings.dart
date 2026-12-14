import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_endpoints.dart';

/// Menyimpan alamat server (base URL API) yang dapat diubah pengguna tanpa
/// perlu membangun ulang aplikasi. Nilai disimpan di [SharedPreferences].
class ServerSettings extends ChangeNotifier {
  ServerSettings._();

  static final ServerSettings instance = ServerSettings._();

  static const String _prefsKey = 'api_base_url';
  static const String exampleUrl =
      'http://192.168.1.5/jaminan_legal_api/api';
  String get baseUrl => ApiEndpoints.baseUrl;
  String get defaultBaseUrl => ApiEndpoints.defaultBaseUrl;

  /// Muat alamat server tersimpan. Panggil sebelum `runApp`.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey)?.trim();
    ApiEndpoints.setBaseUrl(
      (saved != null && saved.isNotEmpty)
          ? normalize(saved)
          : ApiEndpoints.defaultBaseUrl,
    );
    notifyListeners();
  }

  /// Simpan alamat server baru setelah dinormalisasi.
  Future<void> save(String rawUrl) async {
    final normalized = normalize(rawUrl);
    ApiEndpoints.setBaseUrl(normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized);
    notifyListeners();
  }

  /// Kembalikan ke alamat bawaan platform.
  Future<void> reset() async {
    ApiEndpoints.setBaseUrl(ApiEndpoints.defaultBaseUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    notifyListeners();
  }

  /// Tambahkan skema `http://` bila belum ada dan buang garis miring di akhir.
  static String normalize(String input) {
    var value = input.trim();
    if (value.isEmpty) return value;
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(value)) {
      value = 'http://$value';
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
  /// Validasi alamat server. Mengembalikan pesan error atau `null` bila valid.
  static String? validate(String input) {
    final value = normalize(input);
    if (value.isEmpty) return 'Alamat server tidak boleh kosong.';
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Alamat server tidak valid. Contoh: $exampleUrl';
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return 'Skema alamat harus http atau https.';
    }
    return null;
  }
}
