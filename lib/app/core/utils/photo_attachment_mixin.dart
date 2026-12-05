import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/network/api_client.dart';
import 'app_utils.dart';
import 'image_utils.dart';

typedef PhotoPicker = Future<PickedImage?> Function(ImageSource source);

/// Foto pendukung pengajuan: maksimal [maxPhotos], masing-masing [maxPhotoBytes]
/// (batas server), dikirim sebagai field `dokumen`.
mixin PhotoAttachmentMixin on GetxController {
  static const maxPhotos = 5;
  static const maxPhotoBytes = 10 * 1024 * 1024;

  static Future<PickedImage?> defaultPicker(ImageSource source) =>
      ImageUtils.pick(source: source, maxBytes: maxPhotoBytes);

  /// Pemilih gambar; bisa diganti di tes.
  PhotoPicker get photoPicker;

  final photos = <PickedImage>[].obs;

  Future<void> addPhoto(ImageSource source) async {
    if (photos.length >= maxPhotos) {
      AppUtils.showWarning('Batas foto tercapai', 'Maksimal $maxPhotos foto.');
      return;
    }
    try {
      final image = await photoPicker(source);
      if (image != null) photos.add(image);
    } on ImageValidationException catch (e) {
      AppUtils.showWarning('Upload gagal', e.message);
    }
  }

  void removePhoto(int index) {
    if (index >= 0 && index < photos.length) photos.removeAt(index);
  }

  List<ApiFile> photoFiles() => [
    for (final p in photos)
      ApiFile(field: 'dokumen', bytes: p.bytes, filename: p.filename),
  ];
}
