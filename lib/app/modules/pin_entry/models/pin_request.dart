/// Aksi yang disahkan dengan PIN transaksi, diserahkan ke layar PIN.
///
/// PIN hanya diteruskan ke [submit] lalu dibuang: tidak disimpan, tidak
/// di-log, dan tidak dikirim lewat argumen navigasi.
class PinRequest<T> {
  const PinRequest({
    required this.description,
    required this.submit,
    this.loadingMessage = 'Memproses...',
    this.errorTitle = 'Gagal',
  });

  /// Keterangan aksi di bawah judul, mis. "Ajukan setoran Rp. 100.000".
  final String description;

  /// Mengirim aksi dengan PIN yang diketik; hasilnya dikembalikan ke pemanggil.
  final Future<T> Function(String pin) submit;

  final String loadingMessage;

  /// Judul toast bila gagal karena hal lain selain PIN.
  final String errorTitle;
}
