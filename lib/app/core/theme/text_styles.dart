import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  // Skala Tipografi - Poppins (halaman auth sesuai desain Figma)

  // Heading 2: 24px | 700 Bold | line 32
  static TextStyle get poppinsHeading => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 32 / 24,
        color: AppColors.textDark,
      );

  // Body large: 16px | 400 Regular | line 24
  static TextStyle get poppinsBodyLarge => GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: AppColors.textDark,
      );

  // Body regular: 14px | 400 Regular | line 20
  static TextStyle get poppinsBody => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: AppColors.textDark,
      );

  // Body semibold: 14px | 600 SemiBold | line 20
  static TextStyle get poppinsBodySemiBold => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: AppColors.textDark,
      );

  // Heading 3: 20px | 700 Bold | line 28
  static TextStyle get poppinsHeading3 => GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 28 / 20,
        color: AppColors.textDark,
      );

  // Body medium: 14px | 500 Medium | line 20
  static TextStyle get poppinsBodyMedium => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
        color: AppColors.textDark,
      );

  // Caption: 12px | 400 Regular | line 16
  static TextStyle get poppinsCaption => GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        color: AppColors.textDark,
      );

  // Label: 12px | 500 Medium | line 16
  static TextStyle get label => GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        color: AppColors.textDark,
      );

  // Teks isi input: 14px | 500 Medium | line 16
  static TextStyle get fieldText => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 16 / 14,
        color: AppColors.textDark,
      );

  // Skala Tipografi - Inter

  // display: 36px / 2.25rem | 700 Bold | 1.2 | Halaman hero, jumlah saldo besar
  static TextStyle get display => GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: AppColors.textPrimary,
      );

  // h1: 28px / 1.75rem | 700 Bold | 1.3 | Judul halaman
  static TextStyle get h1 => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.textPrimary,
      );

  // h2: 24px / 1.5rem | 600 SemiBold | 1.3 | Judul section / card
  static TextStyle get h2 => GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppColors.textPrimary,
      );

  // h3: 20px / 1.25rem | 600 SemiBold | 1.4 | Sub-judul
  static TextStyle get h3 => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: AppColors.textPrimary,
      );

  // h4: 16px / 1rem | 600 SemiBold | 1.4 | Label group
  static TextStyle get h4 => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: AppColors.textPrimary,
      );

  // body: 16px / 1rem | 400 Regular | 1.5 | Teks paragraf utama
  static TextStyle get body => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.textPrimary,
      );

  // body-sm: 14px / 0.875rem | 400 Regular | 1.5 | Teks tabel, form, deskripsi
  static TextStyle get bodySm => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.textSecondary,
      );

  // caption: 12px / 0.75rem | 400 Regular | 1.4 | Keterangan, helper text
  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.textSecondary,
      );

  // overline: 11px / 0.6875rem | 500 Medium | 1.5 | Label status, tag, badge
  static TextStyle get overline => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: AppColors.textSecondary,
      );

  // button: 14px / 0.875rem | 600 SemiBold | 1 | Tombol, link aksi
  static TextStyle get button => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.0,
        color: AppColors.surface, // Default button text color is white/surface
      );
}
