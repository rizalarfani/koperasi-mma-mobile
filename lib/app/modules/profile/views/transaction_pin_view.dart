import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/components/bottom_action_bar.dart';
import '../../../core/components/info_alert.dart';
import '../../../core/components/page_header.dart';
import '../../../core/components/password_text_field.dart';
import '../../../core/components/quick_button.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../controllers/transaction_pin_controller.dart';

class TransactionPinView extends GetView<TransactionPinController> {
  const TransactionPinView({super.key});

  static final _digits = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(AppConstants.pinLength),
  ];

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const PageHeader(title: 'PIN Transaksi'),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          const InfoAlert(
            message:
                'PIN 6 digit diminta setiap kali Anda mengirim pengajuan. '
                'Jangan bagikan PIN kepada siapa pun.',
          ),
          const SizedBox(height: 20),
          Obx(
            () => PasswordTextField(
              label: 'PIN lama',
              hint: '6 digit',
              controller: c.oldPinC,
              keyboardType: TextInputType.number,
              inputFormatters: _digits,
              textInputAction: TextInputAction.next,
              errorText: c.oldPinError.value,
              onChanged: (_) => c.oldPinError.value = null,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kosongkan bila Anda belum pernah membuat PIN.',
            style: AppTextStyles.poppinsCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => PasswordTextField(
              label: 'PIN baru',
              hint: '6 digit',
              controller: c.newPinC,
              keyboardType: TextInputType.number,
              inputFormatters: _digits,
              textInputAction: TextInputAction.next,
              errorText: c.newPinError.value,
              onChanged: (_) => c.newPinError.value = null,
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => PasswordTextField(
              label: 'Ulangi PIN baru',
              hint: '6 digit',
              controller: c.confirmC,
              keyboardType: TextInputType.number,
              inputFormatters: _digits,
              textInputAction: TextInputAction.done,
              errorText: c.confirmError.value,
              onChanged: (_) => c.confirmError.value = null,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: QuickButton(
          text: 'Simpan PIN',
          onPressed: c.save,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          borderRadius: 10,
        ),
      ),
    );
  }
}
