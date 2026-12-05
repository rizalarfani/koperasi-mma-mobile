import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Gambar terpilih yang sudah lolos validasi (JPG/JPEG/PNG, maks. 1 MB).
class PickedImage {
  const PickedImage({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;
}

/// Gambar ditolak; [message] siap ditampilkan ke pengguna.
class ImageValidationException implements Exception {
  const ImageValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ImageUtils {
  ImageUtils._();

  static const maxBytes = 1024 * 1024; // 1 MB
  static const allowedExtensions = ['jpg', 'jpeg', 'png'];

  /// Memvalidasi [file]; melempar [ImageValidationException] bila ditolak.
  /// [maxBytes] bawaan 1 MB (KYC dan foto profil); dokumen pinjaman boleh
  /// lebih besar.
  static Future<PickedImage> validate(
    XFile file, {
    int maxBytes = ImageUtils.maxBytes,
  }) async {
    final ext = file.name.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw const ImageValidationException('Format file harus JPG/JPEG/PNG');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw ImageValidationException(
        'Ukuran file maksimal ${maxBytes ~/ (1024 * 1024)} MB',
      );
    }
    return PickedImage(bytes: bytes, filename: file.name);
  }

  /// Memilih gambar dari [source]. `null` bila dibatalkan; melempar
  /// [ImageValidationException] bila tidak valid.
  static Future<PickedImage?> pick({
    ImageSource source = ImageSource.gallery,
    int maxBytes = ImageUtils.maxBytes,
    ImagePicker? picker,
  }) async {
    final file = await (picker ?? ImagePicker()).pickImage(source: source);
    return file == null ? null : validate(file, maxBytes: maxBytes);
  }

  /// Memilih gambar dari galeri (batas 1 MB).
  static Future<PickedImage?> pickFromGallery([ImagePicker? picker]) =>
      pick(picker: picker);
}
