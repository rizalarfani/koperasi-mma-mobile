import '../../home/models/transaksi_simpanan.dart';
import '../../loan/models/loan_record.dart';
import '../../loan/models/pembiayaan_record.dart';

/// Jenis baris di halaman Transaksi.
enum TransaksiKind {
  setor('Setoran Simpanan'),
  tarik('Penarikan Simpanan'),
  angsuran('Angsuran Pinjaman');

  const TransaksiKind(this.label);
  final String label;
}

/// Satu baris gabungan: mutasi simpanan (`/simpanan/riwayat`) atau angsuran
/// yang sudah dibayar, dari pinjaman maupun kredit barang.
class TransaksiItem {
  const TransaksiItem({
    required this.kind,
    required this.title,
    required this.subtitle,
    this.nominal,
    this.date,
    this.status,
    this.simpanan,
    this.loan,
    this.installment,
    this.pembiayaan,
  });

  final TransaksiKind kind;
  final String title;

  /// Keterangan ringkas di bawah judul (metode bayar, angsuran ke-n).
  final String subtitle;
  final double? nominal;
  final DateTime? date;

  /// Teks status dari server; `null` dianggap berhasil.
  final String? status;

  /// Sumber data lengkap untuk halaman detail.
  final TransaksiSimpanan? simpanan;
  final LoanRecord? loan;
  final LoanInstallment? installment;

  /// Terisi bila angsuran ini milik kredit barang.
  final PembiayaanRecord? pembiayaan;

  /// Uang masuk ke simpanan anggota.
  bool get isIncoming => kind == TransaksiKind.setor;

  String get sign => isIncoming ? '+' : '-';

  /// `null`/kosong atau `Berhasil`/`Lunas` dianggap sukses.
  bool get isSuccess {
    final s = status?.trim().toLowerCase();
    return s == null || s.isEmpty || s == 'berhasil' || s == 'lunas';
  }

  /// ID unik untuk referensi di detail.
  String? get reference => simpanan?.uuid ?? installment?.uuid;

  factory TransaksiItem.fromSimpanan(TransaksiSimpanan t) => TransaksiItem(
    kind: t.isTarik ? TransaksiKind.tarik : TransaksiKind.setor,
    title: t.title,
    subtitle: t.metodePembayaran ?? t.jenisSimpanan ?? 'Simpanan',
    nominal: t.nominal,
    date: t.createdAt,
    status: t.status,
    simpanan: t,
  );

  factory TransaksiItem.fromInstallment(LoanRecord loan, LoanInstallment a) =>
      TransaksiItem(
        kind: TransaksiKind.angsuran,
        title: 'Angsuran Pinjaman',
        subtitle: 'Angsuran ke-${a.bulanKe ?? '-'}',
        nominal: a.totalAngsuran,
        date: a.tanggalBayar ?? a.tanggalJatuhTempo,
        status: a.statusPembayaran,
        loan: loan,
        installment: a,
      );

  factory TransaksiItem.fromPembiayaan(
    PembiayaanRecord record,
    LoanInstallment a,
  ) => TransaksiItem(
    kind: TransaksiKind.angsuran,
    title: 'Angsuran Kredit Barang',
    subtitle: 'Angsuran ke-${a.bulanKe ?? '-'}',
    nominal: a.totalAngsuran,
    date: a.tanggalBayar ?? a.tanggalJatuhTempo,
    status: a.statusPembayaran,
    loan: record.loan,
    installment: a,
    pembiayaan: record,
  );
}

/// Kelompok transaksi dalam satu bulan.
class TransaksiGroup {
  const TransaksiGroup(this.month, this.items);
  final DateTime? month;
  final List<TransaksiItem> items;
}

/// Mengelompokkan [items] (sudah terurut) per bulan; urutan dipertahankan.
/// Item tanpa tanggal masuk satu kelompok `month == null` di akhir.
List<TransaksiGroup> groupByMonth(List<TransaksiItem> items) {
  final groups = <TransaksiGroup>[];
  final undated = <TransaksiItem>[];
  for (final item in items) {
    final d = item.date;
    if (d == null) {
      undated.add(item);
      continue;
    }
    final last = groups.isEmpty ? null : groups.last;
    if (last != null &&
        last.month!.year == d.year &&
        last.month!.month == d.month) {
      last.items.add(item);
    } else {
      groups.add(TransaksiGroup(DateTime(d.year, d.month), [item]));
    }
  }
  if (undated.isNotEmpty) groups.add(TransaksiGroup(null, undated));
  return groups;
}
