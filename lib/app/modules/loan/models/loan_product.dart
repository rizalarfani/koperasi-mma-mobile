import '../../../core/utils/json_utils.dart';

/// Cara menghitung bunga pinjaman.
enum InterestType {
  /// Bunga dihitung dari pokok awal, angsuran sama tiap bulan.
  flat('Flat', 'Flat', 'Bunga tetap setiap bulan'),

  /// Anuitas: angsuran tetap, porsi bunga menurun mengikuti sisa pokok.
  effective(
    'Efektif (Anuitas)',
    'Efektif',
    'Angsuran tetap, porsi bunga menurun',
  );

  const InterestType(this.label, this.shortLabel, this.description);
  final String label;

  /// Nama ringkas untuk ringkasan, mis. "Flat".
  final String shortLabel;
  final String description;

  /// `"Flat"` → [flat]; selain itu (mis. `"Efektif"`) → [effective].
  static InterestType fromApi(String? value) =>
      value?.trim().toLowerCase() == 'flat' ? flat : effective;
}

/// Aturan satu produk pinjaman dari `GET /produk-pinjaman`.
class LoanProduct {
  /// Dikirim ke API sebagai `produk_pinjaman_uuid`. `null` hanya pada data uji.
  final String? uuid;
  final String name;

  /// Suku bunga per tahun, dalam persen (12 = 12%/tahun).
  final double annualRatePercent;
  final InterestType interestType;
  final int minAmount;
  final int maxAmount;

  /// Biaya admin sebagai persen dari plafon pinjaman.
  final double adminFeePercent;

  /// Pilihan tenor (bulan) yang ditawarkan di aplikasi.
  final List<int> tenors;

  const LoanProduct({
    this.uuid,
    required this.name,
    required this.annualRatePercent,
    required this.interestType,
    required this.minAmount,
    required this.maxAmount,
    required this.adminFeePercent,
    required this.tenors,
  });

  /// Tenor standar yang ditawarkan; hanya yang ≤ `tenor_max_bulan` produk
  /// yang dipakai (API menerima tenor bebas 1..maksimum, tetapi pilihan
  /// tetap lebih sederhana bagi anggota).
  static const standardTenors = [3, 6, 12, 24, 36];

  /// Pilihan tenor untuk produk dengan tenor maksimum [maxMonths]. Bila
  /// maksimum lebih kecil dari semua tenor standar, hanya [maxMonths] yang
  /// ditawarkan; maksimum yang tidak valid (≤ 0) → kosong.
  static List<int> tenorsFor(int? maxMonths) {
    if (maxMonths == null || maxMonths <= 0) return const [];
    final options = [
      for (final t in standardTenors)
        if (t <= maxMonths) t,
    ];
    return options.isEmpty ? [maxMonths] : options;
  }

  /// Membaca satu produk dari JSON API. Mengembalikan `null` bila data inti
  /// (uuid, nama, plafon, tenor maksimum) tidak lengkap, supaya produk rusak
  /// tidak tampil setengah-setengah.
  static LoanProduct? tryParse(Map<String, dynamic> json) {
    final uuid = asString(json['uuid']);
    final name = asString(json['nama_produk']);
    final min = asDouble(json['plafon_min']);
    final max = asDouble(json['plafon_max']);
    final tenors = tenorsFor(asInt(json['tenor_max_bulan']));
    if (uuid == null ||
        name == null ||
        min == null ||
        max == null ||
        max < min ||
        tenors.isEmpty) {
      return null;
    }
    return LoanProduct(
      uuid: uuid,
      name: name,
      annualRatePercent: asDouble(json['suku_bunga_tahunan']) ?? 0,
      interestType: InterestType.fromApi(asString(json['tipe_bunga'])),
      minAmount: min.round(),
      maxAmount: max.round(),
      adminFeePercent: asDouble(json['persen_biaya_admin']) ?? 0,
      tenors: tenors,
    );
  }

  /// Pesan galat bila [amount] di luar plafon produk; `null` bila valid.
  String? validateAmount(int amount, String Function(int) format) {
    if (amount < minAmount) return 'Minimal ${format(minAmount)}';
    if (amount > maxAmount) return 'Maksimal ${format(maxAmount)}';
    return null;
  }
}
