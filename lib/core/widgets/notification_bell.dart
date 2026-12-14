import 'package:flutter/material.dart';

import '../../features/notifikasi/services/notification_service.dart';
import '../../models/notification_model.dart';

/// Lonceng notifikasi in-app. Mengambil data dari endpoint /notifikasi.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, this.iconColor});

  final Color? iconColor;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationService _service = NotificationService();
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshBadge();
  }

  Future<void> _refreshBadge() async {
    try {
      final result = await _service.getNotifications();
      if (!mounted) return;
      setState(() => _unread = result.unread);
    } catch (_) {
      // Diamkan kegagalan badge; pengguna tetap dapat membuka dialog.
    }
  }

  Future<void> _openNotifications() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _NotificationDialog(
        service: _service,
        onChanged: _refreshBadge,
      ),
    );
    await _refreshBadge();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.iconColor ?? const Color(0xFF64748B);
    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: _openNotifications,
          icon: Icon(Icons.notifications_outlined, color: color),
        ),
        if (_unread > 0)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(minWidth: 16),
              child: Text(
                _unread > 99 ? '99+' : '$_unread',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationDialog extends StatefulWidget {
  const _NotificationDialog({required this.service, required this.onChanged});

  final NotificationService service;
  final Future<void> Function() onChanged;

  @override
  State<_NotificationDialog> createState() => _NotificationDialogState();
}

class _NotificationDialogState extends State<_NotificationDialog> {
  bool _loading = true;
  String? _error;
  List<NotificationModel> _items = const [];
  int _unread = 0;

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
      final result = await widget.service.getNotifications();
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _unread = result.unread;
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

  Future<void> _markRead(NotificationModel item) async {
    if (item.isRead) return;
    try {
      await widget.service.markRead(item.id);
      await _load();
      await widget.onChanged();
    } catch (_) {}
  }

  Future<void> _markAllRead() async {
    try {
      await widget.service.markAllRead();
      await _load();
      await widget.onChanged();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Expanded(child: Text('Notifikasi')),
          if (_unread > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Tandai semua'),
            ),
        ],
      ),
      content: SizedBox(
        width: 460,
        height: 420,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 8),
                    TextButton(onPressed: _load, child: const Text('Coba lagi')),
                  ],
                ),
              )
            : _items.isEmpty
            ? const Center(child: Text('Belum ada notifikasi.'))
            : ListView.separated(
                itemCount: _items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return ListTile(
                    dense: true,
                    leading: Icon(
                      item.isRead
                          ? Icons.mark_email_read_outlined
                          : Icons.mark_email_unread_outlined,
                      color: item.isRead
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1D4ED8),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: item.isRead
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(item.message),
                    onTap: () => _markRead(item),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
