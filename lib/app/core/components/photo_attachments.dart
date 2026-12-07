import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import '../utils/image_utils.dart';
import '../utils/photo_attachment_mixin.dart';
import 'dashed_border_box.dart';

/// Foto lampiran pengajuan: pratinjau yang bisa dihapus, lalu kotak
/// putus-putus "Tambah foto" yang membuka pilihan Galeri/Kamera. Kotak
/// hilang bila batas [max] foto tercapai.
class PhotoAttachments extends StatelessWidget {
  const PhotoAttachments({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
    this.max = PhotoAttachmentMixin.maxPhotos,
  });

  final RxList<PickedImage> photos;
  final ValueChanged<ImageSource> onAdd;
  final ValueChanged<int> onRemove;
  final int max;

  Future<void> _chooseSource(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _SourceSheet(),
    );
    if (source != null) onAdd(source);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final count = photos.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (count > 0) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < count; i++)
                  _Thumbnail(image: photos[i], onRemove: () => onRemove(i)),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (count < max)
            _AddTile(
              count: count,
              max: max,
              onTap: () => _chooseSource(context),
            )
          else
            Text(
              'Batas $max foto tercapai. Hapus foto untuk menggantinya.',
              style: AppTextStyles.poppinsCaption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      );
    });
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.count, required this.max, required this.onTap});

  final int count;
  final int max;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah foto, $count dari $max',
      // Isi disembunyikan dari pembaca layar, jadi aksi ketuk InkWell ikut
      // hilang: pasang di sini.
      onTap: onTap,
      excludeSemantics: true,
      child: DashedBorderBox(
        fill: AppColors.softSurface,
        radius: 10,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.add_a_photo_outlined,
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tambah foto',
                          style: AppTextStyles.poppinsBodySemiBold.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Galeri atau kamera · JPG/PNG, maks. 10 MB',
                          style: AppTextStyles.poppinsCaption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$count/$max',
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan sumber foto.
class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    Widget option(IconData icon, String label, ImageSource source) => ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.alertBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.primary),
      ),
      title: Text(label, style: AppTextStyles.poppinsBodyMedium),
      onTap: () => Navigator.of(context).pop(source),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineForm,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                'Tambah foto',
                style: AppTextStyles.poppinsBodySemiBold,
              ),
            ),
            option(
              Icons.photo_library_outlined,
              'Pilih dari galeri',
              ImageSource.gallery,
            ),
            option(
              Icons.photo_camera_outlined,
              'Ambil dengan kamera',
              ImageSource.camera,
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.image, required this.onRemove});

  final PickedImage image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                image.bytes,
                fit: BoxFit.cover,
                semanticLabel: 'Foto ${image.filename}',
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.disabledFill,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Semantics(
              button: true,
              label: 'Hapus foto ${image.filename}',
              onTap: onRemove,
              excludeSemantics: true,
              child: InkResponse(
                onTap: onRemove,
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: Color(0xB3000000),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
