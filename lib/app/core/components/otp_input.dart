import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Input kode OTP berupa kotak-kotak digit.
///
/// Satu [TextField] transparan diletakkan di atas kotak sehingga keyboard,
/// paste, dan hapus bekerja normal, sementara kotak hanya menampilkan digit.
class OtpInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final ValueChanged<String>? onChanged;

  const OtpInput({
    super.key,
    required this.controller,
    required this.focusNode,
    this.length = 6,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 55,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final text = controller.text;
              return Row(
                children: [
                  for (int i = 0; i < length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _OtpBox(
                        digit: i < text.length ? text[i] : '',
                        highlighted: i < text.length ||
                            (focusNode.hasFocus && i == text.length),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          Positioned.fill(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              maxLength: length,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: onChanged,
              enableInteractiveSelection: false,
              showCursor: false,
              style: const TextStyle(color: Colors.transparent),
              cursorColor: Colors.transparent,
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                fillColor: Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final String digit;
  final bool highlighted;

  const _OtpBox({required this.digit, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.otpBorder,
        ),
      ),
      child: Text(digit, style: AppTextStyles.poppinsHeading),
    );
  }
}
