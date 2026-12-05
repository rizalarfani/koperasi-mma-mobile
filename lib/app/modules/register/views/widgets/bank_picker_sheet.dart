import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/components/sheet_close_button.dart';
import '../../../../core/components/app_shimmer.dart';
import '../../../../core/components/error_retry_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../models/bank.dart';

/// Bottom sheet "Pilih Bank" dengan kolom pencarian.
class BankPickerSheet extends StatefulWidget {
  /// Daftar & status pemuatan dari controller (reaktif, sheet ikut berubah
  /// saat data tiba atau gagal).
  final RxList<Bank> banks;
  final RxBool isLoading;
  final RxnString error;
  final VoidCallback onRetry;
  final ValueChanged<Bank> onSelected;
  final VoidCallback onClose;

  const BankPickerSheet({
    super.key,
    required this.banks,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onSelected,
    required this.onClose,
  });

  @override
  State<BankPickerSheet> createState() => _BankPickerSheetState();
}

class _BankPickerSheetState extends State<BankPickerSheet> {
  String _query = '';

  List<Bank> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.banks.toList();
    return widget.banks
        .where((b) => b.displayName.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    // Tinggi tetap 560 (sesuai Figma), menyesuaikan layar yang pendek.
    final height = (MediaQuery.of(context).size.height * 0.66).clamp(
      0.0,
      560.0,
    );

    return Container(
      height: height,
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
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
          const SizedBox(height: 16),
          SizedBox(
            height: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pilih Bank',
                  style: AppTextStyles.poppinsHeading3.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                SheetCloseButton(onPressed: widget.onClose),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cari dan pilih bank rekening Anda.',
            style: AppTextStyles.poppinsBody.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _SearchField(onChanged: (v) => setState(() => _query = v)),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(() {
              if (widget.banks.isEmpty) {
                if (widget.isLoading.value) {
                  return const _BankSkeleton();
                }
                return SingleChildScrollView(
                  child: ErrorRetryView(
                    message:
                        widget.error.value ?? 'Daftar bank belum tersedia.',
                    onRetry: widget.onRetry,
                  ),
                );
              }
              final banks = _filtered;
              if (banks.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Bank tidak ditemukan',
                      style: AppTextStyles.poppinsBody.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: banks.length,
                itemBuilder: (context, i) => _BankTile(
                  bank: banks[i],
                  onTap: () => widget.onSelected(banks[i]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _SearchField({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.outlineForm),
    );
    return TextField(
      onChanged: onChanged,
      style: AppTextStyles.fieldText,
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: 'Cari nama bank',
        hintStyle: AppTextStyles.fieldText.copyWith(
          color: AppColors.textSecondary,
        ),
        prefixIcon: const Icon(
          Icons.search,
          size: 20,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

class _BankTile extends StatelessWidget {
  final Bank bank;
  final VoidCallback onTap;

  const _BankTile({required this.bank, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.listDivider)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.softSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.account_balance_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bank.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.poppinsBodyMedium,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder shimmer daftar bank (ikon + satu baris nama) saat memuat.
class _BankSkeleton extends StatelessWidget {
  const _BankSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerList(
      itemCount: 7,
      spacing: 0,
      itemBuilder: (_) => const SizedBox(
        height: 60,
        child: Row(
          children: [
            ShimmerBox(width: 40, height: 40, radius: 10),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 14)),
            SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}
