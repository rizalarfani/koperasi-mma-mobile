import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/components/app_shimmer.dart';
import '../../../core/components/error_retry_view.dart';
import '../../../core/components/page_header.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_utils.dart';
import '../../profile/models/user_profile.dart';
import '../controllers/personal_detail_controller.dart';

class PersonalDetailView extends GetView<PersonalDetailController> {
  const PersonalDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PageHeader(title: 'Detail Data Diri'),
      body: Obx(() {
        final p = c.profile.value;
        if (p == null) {
          return c.isLoading.value
              ? const _DetailSkeleton()
              : ErrorRetryView(
                  message: c.error.value ?? 'Gagal memuat data diri.',
                  onRetry: c.retry,
                );
        }
        return _Content(profile: p, onEdit: c.editData);
      }),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.profile, required this.onEdit});
  final UserProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: Icons.person_outline, title: 'Data Diri'),
          const SizedBox(height: 14),
          _Row('Nama Lengkap', AppUtils.orDash(p.namaLengkap)),
          _Row('No. Anggota', AppUtils.orDash(p.nipy)),
          _Row('Tempat, Tgl Lahir', _birth(p)),
          _Row('Jenis Kelamin', AppUtils.orDash(p.jenisKelamin)),
          _Row('Agama', AppUtils.orDash(p.agama)),
          _Row('Email', AppUtils.orDash(p.email)),
          _Row('No. Handphone', AppUtils.orDash(p.noHandphone)),
          _Row('Alamat', AppUtils.orDash(p.alamat)),
          _Row('Kode Pos', AppUtils.orDash(p.kodePos)),
          const _Divider(),
          const SectionTitle(icon: Icons.work_outline, title: 'Data Pekerjaan'),
          const SizedBox(height: 14),
          _Row('Departemen', AppUtils.orDash(p.departemen)),
          _Row('Jabatan', AppUtils.orDash(p.jabatan)),
          const _Divider(),
          const SectionTitle(icon: Icons.credit_card, title: 'Data Rekening'),
          const SizedBox(height: 14),
          _Row('Nama Bank', AppUtils.orDash(p.namaBank)),
          _Row('No. Rekening', AppUtils.orDash(p.noRekening)),
          // API tidak punya "pemilik rekening"; dianggap sama dengan nama anggota.
          _Row('Atas Nama', AppUtils.orDash(p.namaLengkap)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: Text(
                'Ubah Data',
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
    );
  }
}

/// Mis. `Surabaya, 17 Agu 1994`; bagian yang kosong dilewati.
String _birth(UserProfile p) {
  final date = DateTime.tryParse(p.tanggalLahir ?? '');
  return AppUtils.orDash(
    [
      p.tempatLahir,
      if (date != null) AppUtils.formatDate(date),
    ].nonNulls.join(', '),
  );
}

/// Placeholder shimmer seluruh halaman (3 seksi: judul + baris label/nilai).
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  Widget _section(int rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ShimmerBox(width: 120, height: 16),
      const SizedBox(height: 18),
      for (var i = 0; i < rows; i++)
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              ShimmerBox(width: 100, height: 12),
              SizedBox(width: 23),
              Expanded(child: ShimmerBox(height: 12)),
            ],
          ),
        ),
      const SizedBox(height: 14),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: AppShimmer(
        child: Column(children: [_section(5), _section(2), _section(3)]),
      ),
    );
  }
}

/// Judul seksi dengan ikon (dipakai di halaman detail & ubah data diri).
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.textDark),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            style: AppTextStyles.poppinsBodyLarge.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 16),
    child: Divider(height: 1, thickness: 1, color: AppColors.listDivider),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 123,
            child: Text(
              label,
              style: AppTextStyles.poppinsCaption.copyWith(
                color: const Color(0xFF9A9A9A),
                height: 20 / 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.poppinsCaption.copyWith(
                fontWeight: FontWeight.w500,
                height: 20 / 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
