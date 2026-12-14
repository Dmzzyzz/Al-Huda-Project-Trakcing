import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../services/master_service.dart';
import '../views/desktop/master_data_desktop_view.dart';
import '../views/mobile/master_data_mobile_view.dart';

class MasterDataPage extends StatefulWidget {
  const MasterDataPage({super.key});

  @override
  State<MasterDataPage> createState() => _MasterDataPageState();
}

class _MasterDataPageState extends State<MasterDataPage> {
  final _service = MasterService();
  final Map<String, List<Map<String, dynamic>>> _data = {};
  Map<String, dynamic>? _kantorPusat;
  bool _loading = true;
  String? _error;

  static const _resources = ['cabang', 'notaris', 'users', 'jenis'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait(
        _resources.map((resource) => _service.getList(resource)),
      );
      Map<String, dynamic>? kantorPusat;
      try {
        final info = await _service.getKantorPusat();
        if (info.isNotEmpty) kantorPusat = info;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        for (var index = 0; index < _resources.length; index++) {
          _data[_resources[index]] = results[index];
        }
        _kantorPusat = kantorPusat;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _edit(String resource, [Map<String, dynamic>? existing]) async {
    final fields = _fields(resource);
    final controllers = {
      for (final field in fields)
        field: TextEditingController(text: existing?[field]?.toString() ?? ''),
    };
    var selectedRole = existing?['role']?.toString() ?? 'KARYAWAN';
    final notarisIdController = TextEditingController(
      text: existing?['notaris_id']?.toString() ?? '',
    );
    String? validationError;

    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: Text(
            '${existing == null ? 'Tambah' : 'Ubah'} ${_title(resource)}',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...fields.map(
                    (field) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: controllers[field],
                        obscureText: field == 'password',
                        keyboardType: field == 'cabang_id'
                            ? TextInputType.number
                            : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: _label(field),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ),
                  if (resource == 'users')
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items:
                          const [
                                'MARKETING',
                                'KARYAWAN',
                                'ADMIN_CABANG',
                                'ADMIN_PUSAT',
                                'KOORDINATOR',
                                'PIC',
                                'NOTARIS',
                              ]
                              .map(
                                (role) => DropdownMenuItem(
                                  value: role,
                                  child: Text(role),
                                ),
                              )
                              .toList(),
                      onChanged: (value) => refreshDialog(
                        () => selectedRole = value ?? selectedRole,
                      ),
                    ),
                  if (resource == 'users' && selectedRole == 'NOTARIS')
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextField(
                        controller: notarisIdController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'ID notaris',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  if (validationError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        validationError!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final payload = <String, dynamic>{
                  for (final field in fields)
                    if (controllers[field]!.text.trim().isNotEmpty)
                      field: controllers[field]!.text.trim(),
                };
                if (resource == 'users') payload['role'] = selectedRole;
                if (resource == 'users' &&
                    selectedRole == 'NOTARIS' &&
                    notarisIdController.text.trim().isNotEmpty) {
                  payload['notaris_id'] = notarisIdController.text.trim();
                }
                if (existing != null) payload['id'] = existing['id'];
                final missingRequired = _requiredFields(resource).any(
                  (field) => (payload[field]?.toString().trim() ?? '').isEmpty,
                );
                final missingNewUserPassword =
                    resource == 'users' &&
                    existing == null &&
                    (payload['password']?.toString().isEmpty ?? true);
                if (missingRequired || missingNewUserPassword) {
                  refreshDialog(
                    () => validationError = 'Lengkapi semua field wajib.',
                  );
                  return;
                }
                if (payload.containsKey('cabang_id')) {
                  payload['cabang_id'] = int.tryParse(
                    payload['cabang_id'].toString(),
                  );
                }
                if (payload.containsKey('notaris_id')) {
                  payload['notaris_id'] = int.tryParse(
                    payload['notaris_id'].toString(),
                  );
                }
                Navigator.pop(context, payload);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    notarisIdController.dispose();
    if (values == null || !mounted) return;

    try {
      await _service.save(resource, values);
      await _load();
    } catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _delete(String resource, Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus data?'),
        content: Text('Hapus ${_itemTitle(resource, item)} dari master?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.delete(resource, int.parse('${item['id']}'));
      await _load();
    } catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = [_kantorPusatCard(), ..._resources.map(_resourceCard)];
    final desktop = AppBreakpoints.isDesktop(context);
    return desktop
        ? MasterDataDesktopView(
            sections: sections,
            loading: _loading,
            error: _error,
            onRefresh: _load,
          )
        : MasterDataMobileView(
            sections: sections,
            loading: _loading,
            error: _error,
            onRefresh: _load,
          );
  }

  Widget _kantorPusatCard() {
    final info = _kantorPusat;
    final alamat = info?['alamat']?.toString().trim() ?? '';
    final telepon = info?['telepon']?.toString().trim() ?? '';
    final subtitle = [
      if (alamat.isEmpty) 'Alamat belum diatur' else alamat,
      if (telepon.isNotEmpty) telepon,
    ].join(' · ');
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kantor Pusat (Tujuan Pengiriman)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah Kantor Pusat',
                  onPressed: _editKantorPusat,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_city_outlined),
              title: Text(info?['nama']?.toString() ?? 'Kantor Pusat'),
              subtitle: Text(subtitle),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editKantorPusat() async {
    final info = _kantorPusat ?? const <String, dynamic>{};
    final namaController = TextEditingController(
      text: info['nama']?.toString() ?? 'Kantor Pusat',
    );
    final alamatController = TextEditingController(
      text: info['alamat']?.toString() ?? '',
    );
    final teleponController = TextEditingController(
      text: info['telepon']?.toString() ?? '',
    );
    String? validationError;

    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: const Text('Ubah Kantor Pusat'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama kantor',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: alamatController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Alamat tujuan pengiriman',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: teleponController,
                    decoration: const InputDecoration(
                      labelText: 'Telepon',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (validationError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        validationError!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final nama = namaController.text.trim();
                final alamat = alamatController.text.trim();
                if (nama.isEmpty || alamat.isEmpty) {
                  refreshDialog(
                    () => validationError = 'Nama dan alamat wajib diisi.',
                  );
                  return;
                }
                Navigator.pop(context, <String, dynamic>{
                  'nama': nama,
                  'alamat': alamat,
                  'telepon': teleponController.text.trim(),
                });
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    namaController.dispose();
    alamatController.dispose();
    teleponController.dispose();
    if (values == null || !mounted) return;
    try {
      await _service.saveKantorPusat(values);
      await _load();
    } catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Widget _resourceCard(String resource) {
    final items = _data[resource] ?? const <Map<String, dynamic>>[];
    final canEdit = resource != 'jenis';
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_title(resource)} (${items.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (canEdit)
                  IconButton(
                    tooltip: 'Tambah ${_title(resource)}',
                    onPressed: () => _edit(resource),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
              ],
            ),
            if (items.isEmpty)
              const ListTile(title: Text('Belum ada data.'), dense: true)
            else
              ...items.map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_itemTitle(resource, item)),
                  subtitle: Text(_itemSubtitle(resource, item)),
                  trailing: canEdit
                      ? PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') _edit(resource, item);
                            if (action == 'delete') _delete(resource, item);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Ubah')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<String> _fields(String resource) => switch (resource) {
    'cabang' => ['kode_cabang', 'nama_cabang', 'alamat', 'telepon'],
    'notaris' => ['nama', 'nama_kantor', 'alamat', 'telepon', 'email'],
    'users' => ['cabang_id', 'nama', 'username', 'email', 'password'],
    _ => const [],
  };

  List<String> _requiredFields(String resource) => switch (resource) {
    'cabang' => ['kode_cabang', 'nama_cabang'],
    'notaris' => ['nama'],
    'users' => ['nama', 'username', 'email'],
    _ => const [],
  };

  String _title(String resource) => switch (resource) {
    'cabang' => 'Cabang',
    'notaris' => 'Notaris',
    'users' => 'Pengguna',
    _ => 'Jenis Pengikatan',
  };

  String _label(String field) => switch (field) {
    'kode_cabang' => 'Kode cabang',
    'nama_cabang' => 'Nama cabang',
    'nama_kantor' => 'Nama kantor',
    'cabang_id' => 'ID cabang (kosongkan jika pusat)',
    'nama' => 'Nama',
    'username' => 'Username',
    'email' => 'Email',
    'password' => 'Password (kosongkan jika tidak diubah)',
    'alamat' => 'Alamat',
    'telepon' => 'Telepon',
    _ => field,
  };

  String _itemTitle(String resource, Map<String, dynamic> item) =>
      switch (resource) {
        'cabang' => '${item['nama_cabang'] ?? ''}',
        'notaris' => '${item['nama'] ?? ''}',
        'users' => '${item['nama'] ?? ''}',
        _ => '${item['nama'] ?? ''}',
      };

  String _itemSubtitle(String resource, Map<String, dynamic> item) =>
      switch (resource) {
        'cabang' => '${item['kode_cabang'] ?? ''} · ${item['telepon'] ?? '-'}',
        'notaris' =>
          '${item['nama_kantor'] ?? '-'} · ${item['telepon'] ?? '-'}',
        'users' => '${item['role'] ?? ''} · ${item['email'] ?? ''}',
        _ => '${item['kode'] ?? ''}',
      };

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.replaceFirst('Exception: ', ''))),
    );
  }
}
