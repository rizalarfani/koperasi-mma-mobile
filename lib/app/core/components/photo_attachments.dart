import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import '../utils/image_utils.dart';

/// Baris foto lampiran: pratinjau kecil yang bisa dihapus, plus tombol
/// Galeri dan Kamera.
class PhotoAttachments extends StatelessWidget {
  const PhotoAttachments({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });

  final RxList<PickedImage> photos;
  final ValueChanged<ImageSource> onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < photos.length; i++)
            _Thumbnail(image: photos[i], onRemove: () => onRemove(i)),
          _AddButton(
            icon: Icons.photo_library_outlined,
            label: 'Galeri',
            onTap: () => onAdd(ImageSource.gallery),
          ),
          _AddButton(
            icon: Icons.photo_camera_outlined,
            label: 'Kamera',
            onTap: () => onAdd(ImageSource.camera),
          ),
        ],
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
      width: 76,
      height: 76,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                image.bytes,
                width: 68,
                height: 68,
                fit: BoxFit.cover,
                semanticLabel: 'Foto ${image.filename}',
                errorBuilder: (_, _, _) => Container(
                  width: 68,
                  height: 68,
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
              child: InkResponse(
                onTap: onRemove,
                radius: 20,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 12),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 14,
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

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.uploadBorder),
            color: AppColors.softSurface,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: AppColors.primary),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
