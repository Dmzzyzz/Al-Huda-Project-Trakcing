import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../config/server_settings.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_colors.dart';

/// Membuka dialog pengaturan alamat server API.
///
/// Mengembalikan `true` bila alamat server disimpan/diubah.
Future<bool> showServerSettingsDialog(BuildContext context) async {
  final changed = await showDialog<bool>(
    context: context,
    builder: (_) => const _ServerSettingsDialog(),
  );
  return changed ?? false;
}

class _ServerSettingsDialog extends StatefulWidget {
  const _ServerSettingsDialog();

  @override
  State<_ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<_ServerSettingsDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  bool _testing = false;
  bool _changed = false;
  String? _testMessage;
  bool? _testOk;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ServerSettings.instance.baseUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _testing = true;
      _testMessage = null;
      _testOk = null;
    });
    final url = ApiEndpoints.ping(ServerSettings.normalize(_controller.text));
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        // Status apa pun tetap dianggap "server terjangkau" selain error jaringan.
        validateStatus: (code) => code != null && code < 500,
      ),
    );
    try {
      final response = await dio.get(url);
      if (!mounted) return;
      setState(() {
        _testOk = true;
        _testMessage =
            'Server dapat dijangkau (HTTP ${response.statusCode}).';
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _testOk = false;
        _testMessage = _describeConnectionError(error);
      });
    } finally {
      dio.close();
      if (mounted) setState(() => _testing = false);
    }
  }

  /// Ubah error jaringan menjadi pesan yang mudah didiagnosis.
  String _describeConnectionError(DioException error) {
    final target = '${ServerSettings.normalize(_controller.text)}/ping.php';
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi melebihi batas waktu (timeout). Periksa IP dan jaringan.';
      case DioExceptionType.connectionError:
        final code = error.response?.statusCode;
        if (code != null) {
          return 'Server merespons HTTP $code untuk $target. Periksa path API.';
        }
        return 'Koneksi ditolak (connection refused). Pastikan Apache di XAMPP '
            'sudah aktif dan alamat $target benar.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat server tidak valid (HTTPS).';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      default:
        final code = error.response?.statusCode;
        if (code != null) {
          return 'Server merespons HTTP $code untuk $target.';
        }
        return 'Tidak dapat terhubung ke server. Periksa IP, Apache, dan jaringan.';
    }
  }

  Future<void> _reset() async {
    setState(() => _saving = true);
    await ServerSettings.instance.reset();
    if (!mounted) return;
    setState(() {
      _saving = false;
      _changed = true;
      _controller.text = ServerSettings.instance.baseUrl;
      _testMessage = null;
      _testOk = null;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    await ServerSettings.instance.save(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _changed = true;
      _controller.text = ServerSettings.instance.baseUrl;
    });
    Navigator.of(context).pop(_changed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.dns_rounded, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(child: Text('Pengaturan Server')),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Alamat API server PHP. Ubah bagian IP saat berpindah jaringan '
                'Wi-Fi tanpa perlu membangun ulang aplikasi.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Base URL API',
                  hintText: ServerSettings.exampleUrl,
                  prefixIcon: Icon(Icons.link_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => ServerSettings.validate(value ?? ''),
              ),
              if (_testMessage != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _testOk == true
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      size: 18,
                      color: _testOk == true ? Colors.green : AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _testOk == true
                              ? Colors.green.shade700
                              : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _testing || _saving ? null : _testConnection,
                  icon: _testing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering_rounded, size: 18),
                  label: const Text('Tes koneksi'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : _reset,
          child: const Text('Reset default'),
        ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(_changed),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
