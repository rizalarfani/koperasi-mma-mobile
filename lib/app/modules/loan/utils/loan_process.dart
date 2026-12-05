import '../../../core/components/process_tracker.dart';
import '../../../core/utils/app_utils.dart';
import '../models/loan_record.dart';

/// Langkah proses pengajuan untuk [ProcessTracker]: Diajukan → Persetujuan →
/// Pembayaran angsuran → Lunas. Pengajuan ditolak berhenti di "Ditolak".
///
/// Server tidak mengirim tanggal persetujuan, jadi hanya "Diajukan" yang
/// bertanggal.
List<ProcessStep> loanProcessSteps(
  LoanRecord record, {
  String paymentNote = 'Dipotong dari gaji',
  String paidTitle = 'Pinjaman lunas',
}) {
  final status = record.status;
  final note = record.keteranganApproval == null
      ? null
      : 'Catatan koperasi: ${record.keteranganApproval}';
  final submitted = ProcessStep(
    title: 'Diajukan',
    state: ProcessStepState.done,
    date: record.submittedAt == null
        ? null
        : AppUtils.formatDate(record.submittedAt),
  );

  if (status == LoanStatus.ditolak) {
    return [
      submitted,
      ProcessStep(
        title: 'Ditolak',
        state: ProcessStepState.failed,
        detail: note,
      ),
    ];
  }

  final paidOff = status == LoanStatus.lunas;
  // "Diproses" dianggap sudah berjalan hanya bila jadwal angsurannya ada.
  final approved =
      paidOff ||
      status == LoanStatus.disetujui ||
      (status == LoanStatus.diproses && record.angsuran.isNotEmpty);

  final approval = approved
      ? ProcessStep(
          title: 'Disetujui',
          state: ProcessStepState.done,
          detail: note,
        )
      : ProcessStep(
          title: 'Persetujuan',
          state: status == LoanStatus.lainnya
              ? ProcessStepState.pending
              : ProcessStepState.active,
          detail:
              note ??
              switch (status) {
                LoanStatus.menunggu => 'Menunggu persetujuan koperasi',
                LoanStatus.diproses => 'Sedang diproses koperasi',
                _ => record.statusPengajuan,
              },
        );

  final progress = record.angsuran.isEmpty
      ? null
      : '${record.paidCount} dari ${record.angsuran.length} lunas';

  return [
    submitted,
    approval,
    ProcessStep(
      title: 'Pembayaran angsuran',
      state: paidOff
          ? ProcessStepState.done
          : approved
          ? ProcessStepState.active
          : ProcessStepState.pending,
      detail: [paymentNote, if (approved) ?progress].join(' · '),
    ),
    ProcessStep(
      title: paidTitle,
      state: paidOff ? ProcessStepState.done : ProcessStepState.pending,
    ),
  ];
}
