import '../../../core/utils/json_utils.dart';
import 'loan_product.dart';

/// Satu baris jadwal angsuran dari simulasi.
class LoanScheduleRow {
  const LoanScheduleRow({
    required this.month,
    required this.installment,
    required this.principal,
    required this.interest,
    required this.remaining,
  });

  final int month;
  final double installment;
  final double principal;
  final double interest;

  /// Sisa pinjaman setelah angsuran bulan ini.
  final double remaining;

  static LoanScheduleRow? tryParse(Map<String, dynamic> json) {
    final month = asInt(json['bulan']);
    final installment = asDouble(json['angsuran']);
    if (month == null || installment == null) return null;
    return LoanScheduleRow(
      month: month,
      installment: installment,
      principal: asDouble(json['pokok']) ?? 0,
      interest: asDouble(json['bunga']) ?? 0,
      remaining: asDouble(json['sisa_pinjaman']) ?? 0,
    );
  }
}

/// Hasil simulasi pinjaman dari `POST /pinjaman/simulasi`
/// (nilai rupiah dibulatkan untuk tampilan; angka asli ada di server).
class LoanSimulation {
  final LoanProduct product;
  final int principal;
  final int tenorMonths;
  final int monthlyInstallment;
  final int totalInterest;
  final int adminFee;

  /// Total yang dibayar selama tenor.
  final int totalPayment;

  /// Dana yang diterima anggota setelah dipotong biaya admin.
  final int netDisbursed;

  /// Porsi pokok dan bunga dalam angsuran bulan pertama.
  final int installmentPrincipal;
  final int installmentInterest;

  /// Estimasi potongan gaji (payroll) bulan berikutnya: angsuran pertama.
  /// Biaya admin tidak masuk karena dipotong saat pencairan.
  final int payrollDeduction;

  /// Jadwal angsuran lengkap per bulan (bisa kosong).
  final List<LoanScheduleRow> schedule;

  const LoanSimulation({
    required this.product,
    required this.principal,
    required this.tenorMonths,
    required this.monthlyInstallment,
    required this.totalInterest,
    required this.adminFee,
    required this.totalPayment,
    required this.netDisbursed,
    required this.installmentPrincipal,
    required this.installmentInterest,
    required this.payrollDeduction,
    this.schedule = const [],
  });

  /// Membaca `data` respons simulasi. [product] adalah produk yang dipilih
  /// anggota. Mengembalikan `null` bila angka intinya tidak ada.
  static LoanSimulation? tryParse(
    LoanProduct product,
    Map<String, dynamic> data,
  ) {
    final sim = asMap(data['simulasi']);
    if (sim == null) return null;
    final principal = asDouble(sim['nominal_pinjaman']);
    final tenor = asInt(sim['tenor_bulan']);
    final monthly = asDouble(sim['angsuran_per_bulan']);
    if (principal == null || tenor == null || monthly == null) return null;

    final schedule = [
      for (final row in asMapList(data['jadwal_angsuran']))
        ?LoanScheduleRow.tryParse(row),
    ];
    final first = schedule.isEmpty ? null : schedule.first;
    final adminFee = asDouble(sim['biaya_admin']) ?? 0;
    final totalPayment = asDouble(sim['total_pembayaran']) ?? monthly * tenor;
    final monthlyRounded = monthly.round();
    // Pokok bulan pertama dibulatkan; bunga = sisanya, supaya pokok + bunga
    // selalu tepat sama dengan angsuran yang tampil (tidak selisih Rp 1).
    final firstPrincipal = (first?.principal ?? principal / tenor).round();

    return LoanSimulation(
      product: product,
      principal: principal.round(),
      tenorMonths: tenor,
      monthlyInstallment: monthlyRounded,
      totalInterest: (asDouble(sim['total_bunga']) ?? totalPayment - principal)
          .round(),
      adminFee: adminFee.round(),
      totalPayment: totalPayment.round(),
      netDisbursed: (asDouble(sim['dana_diterima']) ?? principal - adminFee)
          .round(),
      installmentPrincipal: firstPrincipal,
      installmentInterest: monthlyRounded - firstPrincipal,
      payrollDeduction: (first?.installment ?? monthly).round(),
      schedule: schedule,
    );
  }
}
