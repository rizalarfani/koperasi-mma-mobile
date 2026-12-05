import 'package:get/get.dart';
import '../../../core/utils/paged_list_controller.dart';
import '../../../data/network/api_response.dart';
import '../../../services/loan_service.dart';
import '../models/loan_record.dart';

/// Tab Pinjam, segmen "Dana Tunai": riwayat pengajuan pinjaman anggota.
class LoanListController extends PagedListController<LoanRecord> {
  LoanListController({required this.service, bool showPembiayaan = false})
    : showPembiayaan = showPembiayaan.obs;

  final LoanService service;

  static const pageSize = 10;

  /// Segmen yang tampil di tab Pinjam: `true` = Kredit Barang.
  final RxBool showPembiayaan;

  /// `null` = semua status.
  final status = Rxn<LoanStatus>();

  void setStatus(LoanStatus? value) {
    if (value == status.value) return;
    status.value = value;
    load();
  }

  @override
  Future<({List<LoanRecord> items, PageMeta? meta})> fetchPage(int page) =>
      service.getRiwayat(
        page: page,
        limit: pageSize,
        status: status.value?.apiValue,
      );
}
