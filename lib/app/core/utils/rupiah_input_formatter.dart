import 'package:flutter/services.dart';

/// Hanya angka, ditampilkan dengan pemisah ribuan titik (`10000000` → `10.000.000`).
class RupiahInputFormatter extends TextInputFormatter {
  static const maxDigits = 12;

  /// `"10.000.000"` → `10000000`; kosong/tanpa angka → `null`.
  static int? parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  /// `200000` → `"200.000"` (tanpa "Rp"), sama dengan hasil mengetik.
  static String format(int value) => _group(value.abs().toString());

  static String _group(String digits) {
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final text = _group(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
