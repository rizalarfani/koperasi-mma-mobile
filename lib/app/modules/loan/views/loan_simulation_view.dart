import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../controllers/loan_simulation_controller.dart';
import '../models/loan_product.dart';
import '../../../core/utils/rupiah_input_formatter.dart';

const _roseBg = Color(0xFFFBF5F6);

/// Jarak antar kartu produk dan antar chip tenor (kelipatan 4dp).
const _gap = 12.0;
const _chipGap = 8.0;

/// Lebar terkecil chip tenor; di bawah ini chip pindah ke baris berikutnya.
const _minChipWidth = 72.0;

class LoanSimulationView extends GetView<LoanSimulationController> {
  const LoanSimulationView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PageHeader(title: 'Simulasi Pinjaman'),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rencanakan pinjamanmu',
              style: AppTextStyles.poppinsHeading3.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih produk, lalu sesuaikan jumlah dan tenor untuk melihat perkiraan angsuran bulanan.',
              style: AppTextStyles.poppinsBody.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Text('Produk Pinjaman', style: AppTextStyles.label),
            const SizedBox(height: 8),
            Obx(() {
              if (c.products.isEmpty) {
                if (c.isLoadingProducts.value) return const _ProductSkeleton();
                final error = c.productsError.value;
                if (error != null) {
                  return ErrorRetryView(
                    compact: true,
                    message: error,
                    onRetry: c.loadProducts,
                  );
                }
              }
              return _ProductChoices(
                products: c.products.toList(),
                selected: c.selectedProduct.value,
                onSelected: c.selectProduct,
              );
            }),
            const SizedBox(height: 24),
            Obx(() {
              final product = c.selectedProduct.value;
              return CustomTextField(
                label: 'Jumlah Pinjaman',
                hint: 'Rp   0',
                controller: c.amountC,
                enabled: product != null,
                keyboardType: TextInputType.number,
                inputFormatters: [RupiahInputFormatter()],
                onChanged: c.onAmountChanged,
                errorText: c.amountError.value,
              );
            }),
            const SizedBox(height: 6),
            Obx(
              () => Text(
                c.selectedProduct.value == null
                    ? 'Pilih jenis produk terlebih dahulu.'
                    : 'Plafon ${AppUtils.formatRupiah(c.selectedProduct.value!.minAmount)} – ${AppUtils.formatRupiah(c.selectedProduct.value!.maxAmount)}.',
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Tenor', style: AppTextStyles.label),
            const SizedBox(height: 8),
            Obx(() {
              final product = c.selectedProduct.value;
              if (product == null) return const _TenorPlaceholder();
              return _TenorChoices(
                tenors: product.tenors,
                selected: c.tenor.value,
                onSelected: (months) =>
                    c.selectTenor(LoanSimulationController.tenorLabel(months)),
              );
            }),
          ],
        ),
      ),
      // Tombol menempel di bawah: ibu jari selalu menjangkaunya, dan
      // keyboard menutupnya saat mengetik nominal (tidak memakan ruang).
      bottomNavigationBar: BottomActionBar(child: _SubmitPanel(controller: c)),
    );
  }
}

/// Daftar kartu produk; satu kartu terpilih.
/// Placeholder shimmer dua kartu produk saat daftar dimuat.
class _ProductSkeleton extends StatelessWidget {
  const _ProductSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppShimmer(
      child: Column(
        children: [
          ShimmerBox(width: double.infinity, height: 92, radius: 12),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 92, radius: 12),
        ],
      ),
    );
  }
}

class _ProductChoices extends StatelessWidget {
  const _ProductChoices({
    required this.products,
    required this.selected,
    required this.onSelected,
  });

  final List<LoanProduct> products;
  final LoanProduct? selected;
  final ValueChanged<LoanProduct> onSelected;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return Text(
        'Produk pinjaman belum tersedia.',
        style: AppTextStyles.poppinsCaption.copyWith(
          color: AppColors.textSecondary,
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < products.length; i++) ...[
          if (i > 0) const SizedBox(height: _gap),
          _ProductCard(
            product: products[i],
            selected: products[i].name == selected?.name,
            onTap: () => onSelected(products[i]),
          ),
        ],
      ],
    );
  }
}

/// Kartu satu produk. Terpilih → bingkai marun dan ketentuan lengkap terbuka.
///
/// Tampilan dibuat tanpa mengubah ukuran bingkai saat dipilih (bingkai digambar
/// di dalam batas kartu), jadi hanya bagian ketentuan yang menambah tinggi.
class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.selected,
    required this.onTap,
  });

  final LoanProduct product;
  final bool selected;
  final VoidCallback onTap;

  static const _radius = 12.0;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final radius = BorderRadius.circular(_radius);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? _roseBg : Colors.white,
        animationDuration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.outlineForm,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _RadioMark(selected: selected, duration: duration),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama + ringkasan di kiri, angka bunga di kanan; keduanya
                      // sejajar dari atas sehingga tidak ada celah di bawah nama.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: AppTextStyles.poppinsBodySemiBold,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Hingga ${AppUtils.formatRupiah(product.maxAmount)}',
                                  style: AppTextStyles.poppinsCaption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  'Tenor ${_tenorRange(product.tenors)}',
                                  style: AppTextStyles.poppinsCaption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _RateStat(percent: product.annualRatePercent),
                        ],
                      ),
                      AnimatedSize(
                        duration: duration,
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: selected
                            ? _ProductDetails(product: product)
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Penanda radio 20px; dekoratif, status terpilih dibaca lewat `Semantics`.
class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected, required this.duration});

  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.neutralGrey,
          width: 2,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: duration,
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Suku bunga sebagai angka utama di kanan kartu: "12%" dengan "per tahun".
class _RateStat extends StatelessWidget {
  const _RateStat({required this.percent});
  final double percent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _pct(percent),
          style: AppTextStyles.poppinsBodyLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        Text(
          'per tahun',
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Ketentuan tambahan produk yang terpilih (hanya baca).
class _ProductDetails extends StatelessWidget {
  const _ProductDetails({required this.product});
  final LoanProduct product;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: _gap),
        Divider(height: 1, color: AppColors.primary.withValues(alpha: 0.15)),
        const SizedBox(height: 8),
        _RuleRow('Metode bunga', product.interestType.label),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            product.interestType.description,
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        _RuleRow('Biaya admin', _pct(product.adminFeePercent)),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.poppinsCaption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: _gap),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.poppinsCaption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pengganti chip tenor sebelum produk dipilih (tenor bergantung produk).
class _TenorPlaceholder extends StatelessWidget {
  const _TenorPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.listDivider),
      ),
      child: Text(
        'Pilih produk pinjaman untuk melihat pilihan tenor.',
        style: AppTextStyles.poppinsCaption.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Chip tenor selebar baris. Lebar dibagi rata supaya tidak ada chip yatim
/// di baris terakhir (mis. 4 chip di layar sempit → 2×2, bukan 3+1).
class _TenorChoices extends StatelessWidget {
  const _TenorChoices({
    required this.tenors,
    required this.selected,
    required this.onSelected,
  });

  final List<int> tenors;
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _chipWidth(constraints.maxWidth, tenors.length);
        return Wrap(
          spacing: _chipGap,
          runSpacing: _chipGap,
          children: [
            for (final months in tenors)
              SizedBox(
                width: width,
                child: _TenorChip(
                  months: months,
                  selected: months == selected,
                  onTap: () => onSelected(months),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Lebar tiap chip agar [count] chip mengisi penuh [maxWidth]: muat sebanyak
/// mungkin per baris (minimal [_minChipWidth]), lalu baris diseimbangkan.
double _chipWidth(double maxWidth, int count) {
  if (count <= 0) return _minChipWidth;
  final fit = math.max(
    1,
    math.min(
      count,
      ((maxWidth + _chipGap) / (_minChipWidth + _chipGap)).floor(),
    ),
  );
  final rows = (count / fit).ceil();
  final perRow = (count / rows).ceil();
  return (maxWidth - _chipGap * (perRow - 1)) / perRow;
}

class _TenorChip extends StatelessWidget {
  const _TenorChip({
    required this.months,
    required this.selected,
    required this.onTap,
  });

  final int months;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final radius = BorderRadius.circular(10);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        animationDuration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.outlineForm,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            // Target sentuh ≥ 48dp.
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$months',
                    style: AppTextStyles.poppinsBodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textDark,
                    ),
                  ),
                  Text(
                    'bulan',
                    style: AppTextStyles.poppinsCaption.copyWith(
                      color: selected ? Colors.white : AppColors.textSecondary,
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

/// Isi bilah bawah: estimasi angsuran (atau langkah yang belum lengkap) dan
/// tombol utama. Tinggi baris info dijaga agar bilah tidak melompat.
class _SubmitPanel extends StatelessWidget {
  const _SubmitPanel({required this.controller});
  final LoanSimulationController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    // Teks nominal bukan Rx, jadi dengarkan controller-nya langsung.
    return ListenableBuilder(
      listenable: c.amountC,
      builder: (context, _) => Obx(() {
        final r = c.result.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  liveRegion: true,
                  child: r == null
                      ? Text(
                          c.incompleteHint ?? '',
                          style: AppTextStyles.poppinsCaption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        )
                      : Row(
                          children: [
                            // Label diberi porsi lebih besar agar muat satu
                            // baris; nominal mengecil (bukan membungkus) bila
                            // sempit, sehingga tinggi bilah tidak melompat.
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Estimasi angsuran per bulan',
                                style: AppTextStyles.poppinsCaption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: _gap),
                            Expanded(
                              flex: 2,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  AppUtils.formatRupiah(r.monthlyInstallment),
                                  style: AppTextStyles.poppinsBodyLarge
                                      .copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            QuickButton(
              text: 'Hitung Simulasi',
              onPressed: r == null ? null : c.submit,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              borderRadius: 10,
            ),
          ],
        );
      }),
    );
  }
}

String _pct(double v) =>
    '${v == v.roundToDouble() ? v.round() : v.toString().replaceAll('.', ',')}%';

/// "6–36 bulan"; satu pilihan → "12 bulan"; kosong → "-".
String _tenorRange(List<int> tenors) {
  if (tenors.isEmpty) return '-';
  final lo = tenors.reduce(math.min);
  final hi = tenors.reduce(math.max);
  return lo == hi ? '$lo bulan' : '$lo–$hi bulan';
}
