import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'custom_text_field.dart';

/// Input password dengan tombol mata untuk show/hide.
class PasswordTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  /// Mis. `TextInputType.number` untuk PIN.
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  /// Pesan galat di bawah kolom.
  final String? errorText;

  const PasswordTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.textInputAction,
    this.onChanged,
    this.keyboardType,
    this.inputFormatters,
    this.errorText,
  });

  @override
  State<PasswordTextField> createState() => _PasswordTextFieldState();
}

class _PasswordTextFieldState extends State<PasswordTextField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: widget.label,
      hint: widget.hint,
      controller: widget.controller,
      obscureText: _hidden,
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      errorText: widget.errorText,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Tampilkan' : 'Sembunyikan',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
