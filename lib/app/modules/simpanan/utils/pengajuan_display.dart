import '../models/pengajuan.dart';

const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Label kelompok untuk pengajuan tanpa tanggal.
const tanpaTanggal = 'Tanpa tanggal';

/// Mengelompokkan pengajuan per bulan diajukan (`created_at`), mis.
/// "November 2026". Urutan kelompok dan isinya mengikuti urutan daftar
/// (server sudah mengurutkan terbaru dulu); yang tanpa tanggal di akhir.
List<(String, List<T>)> groupByMonth<T extends Pengajuan>(List<T> items) {
  final groups = <String, List<T>>{};
  final undated = <T>[];
  for (final item in items) {
    final d = item.createdAt;
    if (d == null) {
      undated.add(item);
      continue;
    }
    groups.putIfAbsent('${_bulan[d.month - 1]} ${d.year}', () => []).add(item);
  }
  return [
    for (final e in groups.entries) (e.key, e.value),
    if (undated.isNotEmpty) (tanpaTanggal, undated),
  ];
}

/// Rekening tujuan yang disamarkan: "ke Bank Mandiri •••• 3741".
/// `null` bila nomor rekening tidak ada.
String? rekeningLabel(String? bank, String? nomor) {
  final digits = nomor?.replaceAll(RegExp(r'\s'), '') ?? '';
  if (digits.isEmpty) return null;
  final last = digits.length <= 4
      ? digits
      : digits.substring(digits.length - 4);
  final name = bank?.trim();
  return 'ke ${name == null || name.isEmpty ? 'rekening' : name} •••• $last';
}
