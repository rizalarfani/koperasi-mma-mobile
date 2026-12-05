import 'package:get/get.dart';

import '../../data/network/api_response.dart';
import '../errors/api_exception.dart';

/// Daftar bertahap per halaman: muat, muat lagi, dan galat. Hanya hasil
/// muatan terbaru yang dipakai (mis. filter diganti selagi memuat).
abstract class PagedListController<T> extends GetxController {
  final items = <T>[].obs;

  /// true sejak awal agar shimmer langsung tampil.
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final hasMore = false.obs;

  int _page = 0;
  int _generation = 0;

  Future<({List<T> items, PageMeta? meta})> fetchPage(int page);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final gen = ++_generation;
    isLoading.value = true;
    error.value = null;
    _page = 0;
    items.clear();
    hasMore.value = false;
    try {
      final result = await fetchPage(1);
      if (gen != _generation) return;
      _page = 1;
      items.assignAll(result.items);
      hasMore.value = result.meta?.hasNext ?? false;
    } on ApiException catch (e) {
      if (gen == _generation) error.value = e.message;
    } catch (_) {
      if (gen == _generation) error.value = 'Terjadi kesalahan tak terduga.';
    } finally {
      if (gen == _generation) isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value || isLoadingMore.value) return;
    final gen = _generation;
    isLoadingMore.value = true;
    try {
      final result = await fetchPage(_page + 1);
      if (gen != _generation) return;
      _page++;
      items.addAll(result.items);
      hasMore.value = result.meta?.hasNext ?? false;
    } catch (_) {
      // Tetap hasMore: pengguna bisa menggulir lagi untuk mencoba ulang.
    } finally {
      isLoadingMore.value = false;
    }
  }
}
