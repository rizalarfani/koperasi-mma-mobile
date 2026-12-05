import '../../home/models/saldo_simpanan.dart';
import '../models/jenis_simpanan.dart';

/// Simpanan yang bisa dipilih sebagai sumber penarikan.
class SumberTarik {
  const SumberTarik({required this.jenis, required this.saldo});

  final JenisSimpanan jenis;
  final double saldo;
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
