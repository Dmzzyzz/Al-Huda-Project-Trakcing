import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

const int _maxPhotoBytes = 5 * 1024 * 1024;

bool get proofCameraSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Mengambil foto bukti langsung dari kamera pada perangkat mobile/web,
/// atau membuka pemilih file sebagai fallback di desktop.
Future<MultipartFile?> captureProofPhoto() async {
  final picker = ImagePicker();
  final XFile? file = await picker.pickImage(
    source: proofCameraSupported ? ImageSource.camera : ImageSource.gallery,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1600,
    imageQuality: 80,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty) {
    throw Exception('Foto barang tidak terbaca.');
  }
  if (bytes.length > _maxPhotoBytes) {
    throw Exception('Ukuran foto melebihi 5 MB.');
  }
  final name = file.name.trim().isEmpty ? 'foto_barang.jpg' : file.name;
  return MultipartFile.fromBytes(bytes, filename: name);
}
