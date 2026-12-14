import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

Future<Uint8List?> showSignaturePadDialog(
  BuildContext context, {
  String title = 'Tanda tangan PIC',
}) {
  return showDialog<Uint8List>(
    context: context,
    builder: (context) => SignaturePadDialog(title: title),
  );
}

class SignaturePadDialog extends StatefulWidget {
  final String title;

  const SignaturePadDialog({super.key, this.title = 'Tanda tangan PIC'});

  @override
  State<SignaturePadDialog> createState() => _SignaturePadDialogState();
}

class _SignaturePadDialogState extends State<SignaturePadDialog> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset>? _activeStroke;
  String? _error;
  bool _saving = false;

  bool get _hasStroke => _strokes.any((stroke) => stroke.length > 1);

  void _startStroke(Offset point) {
    setState(() {
      _activeStroke = <Offset>[point];
      _strokes.add(_activeStroke!);
      _error = null;
    });
  }

  void _extendStroke(Offset point) {
    final stroke = _activeStroke;
    if (stroke == null) return;
    setState(() => stroke.add(point));
  }

  void _endStroke() {
    _activeStroke = null;
  }

  void _clear() {
    setState(() {
      _strokes.clear();
      _activeStroke = null;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!_hasStroke) {
      setState(() => _error = 'Tanda tangan belum diisi.');
      return;
    }
    setState(() => _saving = true);
    try {
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        setState(() {
          _saving = false;
          _error = 'Kanvas tanda tangan belum siap.';
        });
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final bytes = data?.buffer.asUint8List();
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _saving = false;
          _error = 'Gagal menyimpan tanda tangan.';
        });
        return;
      }
      if (!mounted) return;
      Navigator.pop(context, bytes);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan tanda tangan: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gambar tanda tangan pada area putih di bawah ini.'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: RepaintBoundary(
                key: _canvasKey,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (details) => _startStroke(details.localPosition),
                  onPanUpdate: (details) => _extendStroke(details.localPosition),
                  onPanEnd: (_) => _endStroke(),
                  child: Container(
                    color: Colors.white,
                    width: double.infinity,
                    height: 220,
                    child: CustomPaint(painter: _SignaturePainter(_strokes)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : _clear,
          child: const Text('Hapus'),
        ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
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

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;

  _SignaturePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.5, Paint()..color = Colors.black);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
