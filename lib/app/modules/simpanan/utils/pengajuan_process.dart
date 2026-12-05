import '../../../core/components/process_tracker.dart';
import '../../../core/utils/app_utils.dart';
import '../models/pengajuan.dart';

/// Langkah proses pengajuan simpanan untuk [ProcessTracker]. Server tidak
/// mengirim tanggal per langkah, jadi hanya "Diajukan" yang bertanggal.
List<ProcessStep> pengajuanProcessSteps(Pengajuan item) {
  final submitted = ProcessStep(
    title: 'Diajukan',
    state: ProcessStepState.done,
    date: item.createdAt == null ? null : AppUtils.formatDate(item.createdAt),
  );
  return switch (item) {
    PengajuanTarik() => [submitted, ..._tarik(item)],
    PengajuanSetoran() => [submitted, ..._setoran(item)],
  };
}

const _done = ProcessStepState.done;
const _active = ProcessStepState.active;
const _pending = ProcessStepState.pending;

List<ProcessStep> _tarik(PengajuanTarik item) {
  // Catatan penarikan hanya diisi koperasi.
  final note = item.keterangan == null
      ? null
      : 'Catatan koperasi: ${item.keterangan}';
  if (item.status == 'Ditolak') {
    return [
      ProcessStep(
        title: 'Ditolak',
        state: ProcessStepState.failed,
        detail: note,
      ),
    ];
  }
  final settled = item.status == 'Selesai';
  final approved = settled || item.status == 'Disetujui';
  return [
    approved
        ? ProcessStep(title: 'Disetujui', state: _done, detail: note)
        : ProcessStep(
            title: 'Persetujuan',
            state: item.isWaiting ? _active : _pending,
            detail:
                note ??
                (item.isWaiting
                    ? 'Menunggu persetujuan koperasi'
                    : item.status),
          ),
    ProcessStep(
      title: settled ? 'Selesai' : 'Transfer ke rekening',
      state: settled
          ? _done
          : approved
          ? _active
          : _pending,
      detail: settled
          ? 'Dana ditransfer ke rekening Anda'
          : approved
          ? 'Menunggu pencairan oleh koperasi'
          : null,
    ),
  ];
}

List<ProcessStep> _setoran(PengajuanSetoran item) {
  if (item.status == 'Ditolak') {
    return const [
      ProcessStep(title: 'Ditolak', state: ProcessStepState.failed),
    ];
  }
  if (item.status != 'Disetujui') {
    return [
      ProcessStep(
        title: 'Persetujuan',
        state: item.isWaiting ? _active : _pending,
        detail: item.isWaiting ? 'Menunggu persetujuan koperasi' : item.status,
      ),
      const ProcessStep(title: 'Setoran aktif', state: _pending),
    ];
  }
  return [
    const ProcessStep(title: 'Disetujui', state: _done),
    item.isStopped
        ? const ProcessStep(title: 'Setoran dihentikan', state: _done)
        : const ProcessStep(
            title: 'Setoran aktif',
            state: _active,
            detail: 'Berjalan setiap bulan',
          ),
  ];
}
