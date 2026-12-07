import '../../home/models/saldo_simpanan.dart';
import '../models/jenis_simpanan.dart';

/// Simpanan yang bisa dipilih sebagai sumber penarikan.
class SumberTarik {
  const SumberTarik({required this.jenis, required this.saldo});

  final JenisSimpanan jenis;
  final double saldo;

  /// Aturan penarikan simpanan ini untuk [month] (1–12).
  AturanTarik aturan(int month) {
    final bulan = jenis.bulanTarik..sort();
    final bebas = jenis.bisaDitarikKapanSaja != false;
    final boleh = jenis.canWithdrawIn(month);
    final namaBulan = JenisSimpanan.namaBulan(month);
    if (bebas) {
      return AturanTarik(
        kapanSaja: true,
        bolehBulanIni: true,
        judul: 'Bisa ditarik kapan saja',
        status: 'Bulan ini ($namaBulan) bisa ditarik.',
      );
    }
    if (bulan.isEmpty) {
      return const AturanTarik(
        kapanSaja: false,
        bolehBulanIni: false,
        judul: 'Belum ada jadwal penarikan',
        status: 'Simpanan ini belum bisa ditarik. Hubungi koperasi.',
      );
    }
    final daftar = bulan.map(JenisSimpanan.namaBulan).join(', ');
    // Jadwal berikutnya: bulan terdekat setelah ini, atau tahun depan.
    final berikut = bulan.firstWhere(
      (m) => m > month,
      orElse: () => bulan.first,
    );
    return AturanTarik(
      kapanSaja: false,
      bolehBulanIni: boleh,
      judul: 'Hanya bulan tertentu',
      bulan: daftar,
      status: boleh
          ? 'Bulan ini ($namaBulan) bisa ditarik.'
          : 'Bulan ini ($namaBulan) belum bisa ditarik. '
                'Jadwal berikutnya: ${JenisSimpanan.namaBulan(berikut)}.',
    );
  }
}

/// Ringkasan aturan penarikan satu simpanan untuk ditampilkan sebelum anggota
/// mengisi nominal.
class AturanTarik {
  const AturanTarik({
    required this.kapanSaja,
    required this.bolehBulanIni,
    required this.judul,
    required this.status,
    this.bulan,
  });

  /// `true` bila bisa ditarik di bulan mana pun.
  final bool kapanSaja;

  /// `true` bila penarikan boleh diajukan bulan ini.
  final bool bolehBulanIni;

  /// Mis. "Bisa ditarik kapan saja" atau "Hanya bulan tertentu".
  final String judul;

  /// Daftar bulan penarikan (mis. "Januari, Juni"); `null` bila tidak relevan.
  final String? bulan;

  /// Kesimpulan untuk bulan ini.
  final String status;
}

/// Menggabungkan saldo dengan jenis simpanan.
///
/// `GET /simpanan/saldo` tidak mengirim UUID jenis, padahal penarikan
/// membutuhkannya. Pasangan dicari lewat nama + kategori; bila tidak ada atau
/// lebih dari satu, jenis itu tidak ditawarkan (lebih aman daripada menarik
/// dari simpanan yang salah).
List<SumberTarik> sumberTarik(
  List<SaldoSimpanan> saldo,
  List<JenisSimpanan> jenis,
) {
  final result = <SumberTarik>[];
  for (final row in saldo) {
    final nama = row.namaSimpanan;
    final amount = row.saldo ?? 0;
    if (nama == null || amount <= 0) continue;
    final matches = [
      for (final j in jenis)
        if (j.nama == nama && j.kategori == row.jenisSimpanan) j,
    ];
    if (matches.length != 1) continue;
    final match = matches.single;
    if (match.uuid == null || !match.isMemberSelectable) continue;
    result.add(SumberTarik(jenis: match, saldo: amount));
  }
  return result;
}
