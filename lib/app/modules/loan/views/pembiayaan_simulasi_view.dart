import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/custom_dropdown_field.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/info_alert.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/pin_confirm_sheet.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../controllers/pembiayaan_simulasi_controller.dart';
import '../models/pembiayaan_simulasi.dart';

/// "Simulasi Kredit Barang": harga, uang muka, tenor → angsuran dari server.
class PembiayaanSimulasiView extends GetView<PembiayaanSimulasiController> {
  const PembiayaanSimulasiView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'Simulasi Kredit Barang'),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          const InfoAlert(
            message:
                'Tenor maksimal 10 bulan. Angsuran dibayar lewat potong gaji.',
          ),
          const SizedBox(height: 20),
          Obx(
            () => CustomTextField(
              label: 'Harga barang',
              hint: 'Mis. 5.000.000',
              controller: c.priceC,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [RupiahInputFormatter()],
              onChanged: c.onAmountChanged,
              errorText: c.priceError.value,
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => CustomTextField(
              label: 'Uang muka (opsional)',
              hint: 'Kosongkan bila tanpa uang muka',
              controller: c.downC,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [RupiahInputFormatter()],
              onChanged: c.onAmountChanged,
              errorText: c.downError.value,
            ),
          ),
          const SizedBox(height: 20),
          CustomDropdownField(
            label: 'Tenor',
            hint: 'Pilih tenor',
            items: PembiayaanSimulasiController.tenorLabels,
            value: c.tenor.value == null
                ? null
                : PembiayaanSimulasiController.tenorLabel(c.tenor.value!),
            onChanged: c.selectTenor,
          ),
          const SizedBox(height: 24),
          Obx(() {
            final error = c.simulationError.value;
            if (error != null) {
              return ErrorRetryView(
                compact: true,
                message: error,
                onRetry: c.retry,
              );
            }
            if (c.isSimulating.value) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            final result = c.result.value;
            return result == null
                ? const SizedBox.shrink()
                : _Result(result: result);
          }),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Obx(() {
          final hint = c.incompleteHint;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hint != null) ...[
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.poppinsCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              QuickButton(
                text: 'Lanjut Ajukan',
                onPressed: c.result.value == null ? null : c.submit,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                borderRadius: 10,
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.result});

  final SimulasiPembiayaan result;

  @override
  Widget build(BuildContext context) {
    final margin = result.persenMargin;
    final marginLabel = margin == null
        ? 'Margin koperasi'
        : 'Margin koperasi (${_percent(margin)}%)';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Angsuran per bulan',
          style: AppTextStyles.poppinsBody.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppUtils.formatRupiah(result.angsuranPerBulan),
            style: AppTextStyles.poppinsHeading.copyWith(
              color: AppColors.primary,
              fontSize: 30,
              height: 40 / 30,
            ),
          ),
        ),
        Text(
          'selama ${result.input.tenorBulan} bulan',
          style: AppTextStyles.poppinsCaption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        SummaryBox(
          rows: [
            ('Harga barang', AppUtils.formatRupiah(result.input.hargaBarang)),
            (marginLabel, AppUtils.formatRupiah(result.nominalMargin)),
            (
              'Harga jual koperasi',
              AppUtils.formatRupiah(result.hargaJualKoperasi),
            ),
            ('Uang muka', AppUtils.formatRupiah(result.input.uangMuka)),
            ('Yang dibiayai', AppUtils.formatRupiah(result.nilaiPembiayaan)),
          ],
        ),
      ],
    );
  }

  static String _percent(double v) =>
      (v == v.roundToDouble() ? '${v.round()}' : '$v').replaceAll('.', ',');
}
