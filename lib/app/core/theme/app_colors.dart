import 'package:flutter/material.dart';

class AppColors {
  // 1.1 Primary Color
  static const primary = Color(0xFF681727); // Header, navbar, tombol CTA utama
  static const primaryDark = Color(0xFF4A0F1C); // Hover state, elemen tekan
  static const primaryLight = Color(0xFF8B2035); // Aksen aktif, outline fokus

  // 1.2 Secondary & Accent Color
  static const accentKrem = Color(0xFFEADCC5); // Background aksen, card highlight
  static const accentKremDark = Color(0xFFD4C4A8); // Border aksen, divider
  static const accentGold = Color(0xFF8A6508); // Badge premium, ikon penting
  static const accentRose = Color(0xFFA34D5E); // Tombol sekunder, tag, link hover

  // 1.3 Neutral Colors
  static const textPrimary = Color(0xFF1A1014); // Heading, body text
  static const textSecondary = Color(0xFF5C4A50); // Deskripsi, placeholder
  static const border = Color(0xFFD9CED2); // Garis pemisah, outline input
  static const background = Color(0xFFF9F6F3); // Background halaman
  static const surface = Color(0xFFFFFFFF); // Card, modal, form
  static const textDark = Color(0xFF333333); // Label & teks form
  static const outlineForm = Color(0xFFD8D8DC); // Outline input & card form
  static const textPlaceholder = Color(0xFF7A6A70); // Placeholder input
  static const inputBorder = Color(0xFF93858A); // Garis kolom input (≥ 3:1)
  static const alertBackground = Color(0xFFFBEEF0); // Background kotak info
  static const disabledFill = Color(0xFFEEEEEE); // Latar input disabled
  static const disabledText = Color(0xFF787878); // Teks input disabled
  static const neutralGrey = Color(0xFFD9D9D9); // Segmen kosong, radio off
  static const accentGreen = Color(0xFF34C759); // Password kuat
  static const uploadBorder = Color(0xFFE6CACE); // Border kotak upload
  static const softSurface = Color(0xFFFBF7F8); // Latar ikon/tombol tutup sheet
  static const listDivider = Color(0xFFF0EBED); // Garis antar item daftar
  static const otpBorder = Color(0xFFC8C5C5); // Kotak OTP kosong
  static const stepInactive = Color(0xFFDEDEDE); // Titik & garis step belum aktif
  static const shimmerBase = Color(0xFFE8E2E4); // Placeholder loading (dasar)
  static const shimmerHighlight = Color(0xFFF8F5F6); // Placeholder loading (kilau)
  static const avatarBackground = Color(0xFFF4D9D9); // Latar foto profil
  static const sheetBarrier = Color(0x661E1019); // Latar gelap lembar bawah
  static const pageTint = Color(0xFFFBF5F6); // Latar halaman detail
  static const onDarkWarning = Color(0xFFFFD27A); // Peringatan di atas marun

  // 1.4 Feedback & Status Colors
  static const success = Color(0xFF2E7D32); // Transaksi berhasil, status aktif
  static const warning = Color(0xFFA84300); // Perlu tindakan, pending
  static const error = Color(0xFFC62828); // Gagal, tunggakan, error
  static const info = Color(0xFF1565C0); // Notifikasi, tooltip, info panduan
}
