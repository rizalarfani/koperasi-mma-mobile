import 'package:get/get.dart';
import '../../../core/utils/paged_list_controller.dart';
import '../../../data/network/api_response.dart';
import '../../../services/pembiayaan_service.dart';
import '../models/loan_record.dart';
import '../models/pembiayaan_record.dart';

/// Tab Pinjam, segmen "Kredit Barang".
class PembiayaanListController extends PagedListController<PembiayaanRecord> {
  PembiayaanListController({required this.service});

  final PembiayaanService service;

  static const pageSize = 10;

  /// `null` = semua status.
  final status = Rxn<LoanStatus>();

  void setStatus(LoanStatus? value) {
    if (value == status.value) return;
    status.value = value;
    load();
  }

  @override
  Future<({List<PembiayaanRecord> items, PageMeta? meta})> fetchPage(
    int page,
  ) => service.getRiwayat(
    page: page,
    limit: pageSize,
    status: status.value?.apiValue,
  );
}
