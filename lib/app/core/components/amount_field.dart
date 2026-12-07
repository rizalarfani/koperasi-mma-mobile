import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';
import '../utils/rupiah_input_formatter.dart';

/// Kolom nominal rupiah yang besar dan bersih: awalan "Rp", angka tebal,
/// hanya garis bawah (bukan kotak input bawaan), plus badge nominal cepat.
///
/// Mengetik atau mengetuk badge sama-sama memanggil [onChanged] dengan teks
/// berformat ribuan (mis. `"200.000"`).
class AmountField extends StatefulWidget {
  const AmountField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.errorText,
    this.presets = const [],
    this.maxPreset,
    this.helperText,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;

  /// Nominal cepat (rupiah utuh), mis. `[100000, 200000]`.
  final List<int> presets;

  /// Badge terakhir yang mengisi nilai maksimal, mis. ("Semua", 130000).
  /// Tidak tampil bila nilainya ≤ 0.
  final ({String label, int value})? maxPreset;

  /// Keterangan di bawah garis (mis. "Maksimal Rp. 130.000"); disembunyikan
  /// selama ada [errorText].
  final String? helperText;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _set(String text) {
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.errorText;
    final lineColor = error != null
        ? AppColors.error
        : _focus.hasFocus
        ? AppColors.primary
        : AppColors.inputBorder;
    final big = AppTextStyles.poppinsHeading.copyWith(
      fontSize: 28,
      height: 36 / 28,
      color: AppColors.textPrimary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppTextStyles.label),
        Container(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: lineColor,
                width: _focus.hasFocus || error != null ? 2 : 1.5,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Rp',
                style: AppTextStyles.poppinsHeading3.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [RupiahInputFormatter()],
                  onChanged: widget.onChanged,
                  cursorColor: AppColors.primary,
                  style: big,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: '0',
                    hintStyle: big.copyWith(color: AppColors.textPlaceholder),
                  ),
                ),
              ),
              // Ruang tombol selalu disediakan agar garis bawah tidak
              // bergeser saat nominal mulai diisi.
              ValueListenableBuilder(
                valueListenable: widget.controller,
                builder: (_, value, _) => Visibility(
                  visible: value.text.isNotEmpty,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: IconButton(
                    onPressed: () => _set(''),
                    tooltip: 'Hapus nominal',
                    icon: const Icon(Icons.cancel, size: 20),
                    color: AppColors.textPlaceholder,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error,
            style: AppTextStyles.label.copyWith(color: AppColors.error),
          ),
        ] else if (widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.helperText!,
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (widget.presets.isNotEmpty ||
            (widget.maxPreset?.value ?? 0) > 0) ...[
          const SizedBox(height: 12),
          ValueListenableBuilder(
            valueListenable: widget.controller,
            builder: (_, value, _) {
              final current = RupiahInputFormatter.parse(value.text);
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in widget.presets)
                    _PresetBadge(
                      label: RupiahInputFormatter.format(p),
                      selected: current == p,
                      onTap: () => _set(RupiahInputFormatter.format(p)),
                    ),
                  if (widget.maxPreset case (
                    :final label,
                    :final value,
                  ) when value > 0)
                    _PresetBadge(
                      label: label,
                      selected: current == value,
                      onTap: () => _set(RupiahInputFormatter.format(value)),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Badge nominal cepat. Terpilih: marun penuh dengan teks putih.
class _PresetBadge extends StatelessWidget {
  const _PresetBadge({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              label,
              style: AppTextStyles.poppinsBodyMedium.copyWith(
                fontSize: 13,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
