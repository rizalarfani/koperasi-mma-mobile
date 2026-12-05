import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import 'dashed_border_box.dart';

/// Kotak upload dengan border putus-putus. Setelah file dipilih, menampilkan
/// pratinjau gambar ([bytes]); ketuk lagi untuk mengganti.
class FileUploadBox extends StatelessWidget {
  final String label;
  final String placeholder;
  final Uint8List? bytes;
  final VoidCallback onTap;

  const FileUploadBox({
    super.key,
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.bytes,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: DashedBorderBox(
              height: 100,
              child: bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(bytes!, fit: BoxFit.cover),
                    )
                  : _Placeholder(text: placeholder),
            ),
          ),
        ),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String text;

  const _Placeholder({required this.text});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.primary.withValues(alpha: 0.8);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.description_outlined, size: 24, color: color),
        const SizedBox(height: 8),
        Text(text, style: AppTextStyles.label.copyWith(color: color)),
      ],
    );
  }
}
