import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_utils.dart';
import '../../models/member_card.dart';

/// Tampilan kartu anggota (rasio kartu ATM 1,586:1): marun polos, tulisan
/// krem, watermark logo Koperasi Indonesia di tengah, dan QR di kanan bawah.
class MemberCardFace extends StatelessWidget {
  const MemberCardFace({super.key, required this.card});

  final MemberCard card;

  static const _cream = Color(0xFFEADCC5);
  static const _creamSoft = Color(0xB3EADCC5); // krem 70%
  static const _qrInk = Color(0xFF2A0A12);

  /// Logo hitam-putih → garis krem: alpha = 255 − R, warna tetap krem.
  /// Bagian putih jadi transparan, bagian hitam jadi krem.
  static const _toCream = ColorFilter.matrix(<double>[
    0, 0, 0, 0, 234, //
    0, 0, 0, 0, 220,
    0, 0, 0, 0, 197,
    -1, 0, 0, 0, 255,
  ]);

  /// Logo Harkat Negeri (putih di atas marun) → krem tembus pandang:
  /// alpha = (R − marun) / (putih − marun), sehingga latar marun hilang.
  static const _logoToCream = ColorFilter.matrix(<double>[
    0, 0, 0, 0, 234, //
    0, 0, 0, 0, 220,
    0, 0, 0, 0, 197,
    1.821, 0, 0, 0, -189.5,
  ]);

  @override
  Widget build(BuildContext context) {
    // Kartu adalah gambar berukuran tetap (juga disimpan sebagai berkas), jadi
    // teksnya tidak mengikuti ukuran teks sistem. Data yang sama tersedia di
    // bawah kartu sebagai teks biasa.
    return MediaQuery.withNoTextScaling(child: _card());
  }

  Widget _card() {
    return AspectRatio(
      aspectRatio: 1.586,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          color: AppColors.primary,
          child: Stack(
            children: [
              // Watermark logo: di tengah, krem, sangat samar.
              Positioned.fill(
                child: Align(
                  alignment: Alignment.center,
                  child: FractionallySizedBox(
                    heightFactor: 0.9,
                    child: Opacity(
                      opacity: 0.15,
                      child: ColorFiltered(
                        colorFilter: _toCream,
                        child: Image.asset(
                          'assets/images/logo_koperasi_indonesia.webp',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(card: card),
                    Padding(
                      padding: const EdgeInsets.only(right: 104),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kartu anggota',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              letterSpacing: 2.5,
                              color: _cream,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppUtils.orDash(card.namaLengkap),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 24,
                              height: 1.15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Ruang kanan disisakan untuk QR; isi mengecil (bukan
                    // terpotong) bila nomornya panjang.
                    Padding(
                      padding: const EdgeInsets.only(right: 104),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.bottomLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _Field(
                              label: 'No. anggota',
                              value: AppUtils.orDash(card.nomorAnggota),
                              letterSpacing: 1.5,
                            ),
                            const SizedBox(width: 20),
                            _Field(
                              label: 'Bergabung',
                              value: AppUtils.formatDate(card.tanggalBergabung),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 20,
                bottom: 18,
                child: _QrTile(data: card.qrCodeData),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.card});

  final MemberCard card;

  @override
  Widget build(BuildContext context) {
    final legalitas = card.koperasiLegalitas;
    return Column(
      children: [
        Row(
          children: [
            // Logo Harkat Negeri: putih-di-marun diubah menjadi krem tembus pandang.
            SizedBox(
              width: 34,
              height: 40,
              child: ColorFiltered(
                colorFilter: MemberCardFace._logoToCream,
                child: Image.asset(
                  'assets/images/logo_harkat_negeri.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppUtils.orDash(card.koperasiNama),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 16,
                      height: 1.15,
                      color: MemberCardFace._cream,
                    ),
                  ),
                  if (legalitas != null)
                    Text(
                      legalitas,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        color: MemberCardFace._creamSoft,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 0.5,
          color: MemberCardFace._cream.withValues(alpha: 0.28),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.letterSpacing});

  final String label;
  final String value;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: MemberCardFace._creamSoft,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: letterSpacing,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _QrTile extends StatelessWidget {
  const _QrTile({required this.data});

  final String? data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: MemberCardFace._cream,
        borderRadius: BorderRadius.circular(12),
      ),
      child: (data ?? '').isEmpty
          ? const Icon(Icons.qr_code_2, size: 70, color: MemberCardFace._qrInk)
          : QrImageView(
              data: data!,
              padding: EdgeInsets.zero,
              backgroundColor: MemberCardFace._cream,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: MemberCardFace._qrInk,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: MemberCardFace._qrInk,
              ),
            ),
    );
  }
}
