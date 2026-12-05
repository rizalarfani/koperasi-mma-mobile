import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/components/custom_dropdown_field.dart';
import '../../../core/components/custom_text_field.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../personal_detail/views/personal_detail_view.dart'
    show SectionTitle;
import '../controllers/edit_personal_controller.dart';

class EditPersonalView extends GetView<EditPersonalController> {
  const EditPersonalView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PageHeader(title: 'Ubah Data Diri'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle(icon: Icons.person_outline, title: 'Identitas'),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Nama Lengkap',
              hint: '',
              controller: c.nameC,
              enabled: false,
            ),
            const SizedBox(height: 20),
            _field(
              c,
              name: 'tempat_lahir',
              label: 'Tempat Lahir',
              hint: 'Kota kelahiran',
              controller: c.birthPlaceC,
              maxLength: 100,
            ),
            const SizedBox(height: 20),
            Obx(
              () => CustomTextField(
                label: 'Tanggal Lahir',
                hint: 'Pilih tanggal',
                controller: c.birthDateC,
                readOnly: true,
                onTap: () => _pickBirthDate(context, c),
                suffixIcon: const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                errorText: c.fieldErrors['tanggal_lahir'],
              ),
            ),
            const SizedBox(height: 20),
            // `Obx` agar pilihan terisi bila profil baru selesai dimuat.
            Obx(
              () => CustomDropdownField(
                key: ValueKey(c.gender.value),
                label: 'Jenis Kelamin',
                hint: 'Pilih jenis kelamin',
                items: EditPersonalController.genders,
                value: c.gender.value,
                onChanged: c.setGender,
              ),
            ),
            Obx(() => _error(c.fieldErrors['jenis_kelamin'])),
            const SizedBox(height: 20),
            _field(
              c,
              name: 'agama',
              label: 'Agama',
              hint: 'Agama',
              controller: c.religionC,
              maxLength: 50,
            ),
            const _SectionDivider(),
            const SectionTitle(
              icon: Icons.contact_phone_outlined,
              title: 'Kontak & Alamat',
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Email',
              hint: '',
              controller: c.emailC,
              enabled: false,
              borderColor: AppColors.success,
              suffixIcon: const Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
                size: 22,
              ),
            ),
            const SizedBox(height: 20),
            _field(
              c,
              name: 'no_handphone',
              label: 'No Handphone/Whatsapp',
              hint: '08xxxxxxxxxx',
              controller: c.phoneC,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 20),
            Obx(
              () => CustomTextField(
                label: 'Alamat Lengkap',
                hint: 'Masukkan alamat lengkap',
                controller: c.addressC,
                multilineHeight: 120,
                errorText: c.fieldErrors['alamat'],
                onChanged: (_) => c.clearError('alamat'),
              ),
            ),
            const SizedBox(height: 20),
            _field(
              c,
              name: 'kode_pos',
              label: 'Kode Pos',
              hint: 'Kode pos',
              controller: c.postalCodeC,
              keyboardType: TextInputType.number,
              maxLength: 10,
              digitsOnly: true,
            ),
            const _SectionDivider(),
            const SectionTitle(
              icon: Icons.work_outline,
              title: 'Data Pekerjaan',
            ),
            const SizedBox(height: 16),
            _field(
              c,
              name: 'departemen',
              label: 'Departemen',
              hint: 'Departemen',
              controller: c.departmentC,
            ),
            const SizedBox(height: 20),
            _field(
              c,
              name: 'jabatan',
              label: 'Jabatan',
              hint: 'Jabatan',
              controller: c.positionC,
              maxLength: 100,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: c.save,
                icon: const Icon(Icons.save_outlined, size: 22),
                label: Text(
                  'Simpan Data',
                  style: AppTextStyles.poppinsBodyLarge.copyWith(
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _field(
    EditPersonalController c, {
    required String name,
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    int? maxLength,
    bool digitsOnly = false,
  }) => Obx(
    () => CustomTextField(
      label: label,
      hint: hint,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: [
        if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      errorText: c.fieldErrors[name],
      onChanged: (_) => c.clearError(name),
    ),
  );

  static Widget _error(String? message) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            message,
            style: AppTextStyles.label.copyWith(color: AppColors.error),
          ),
        );

  /// Nama bulan di kalender masih bahasa Inggris: lokalisasi Material butuh
  /// paket `flutter_localizations` yang belum dipasang.
  static Future<void> _pickBirthDate(
    BuildContext context,
    EditPersonalController c,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final first = EditPersonalController.earliestBirthDate;
    final last = DateTime.now();
    var initial = c.birthDate.value ?? DateTime(1990);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Tanggal lahir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null) c.setBirthDate(picked);
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Divider(height: 1, thickness: 1, color: AppColors.listDivider),
  );
}
