/// Metadata paginasi. Backend memakai dua format berbeda:
/// `total` / `totalPages` (banner) dan `total_data` / `total_page` (pengajuan).
class PageMeta {
  const PageMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasNext => page < totalPages;

  static PageMeta? tryParse(Object? meta) {
    if (meta is! Map) return null;
    int read(List<String> keys, int fallback) {
      for (final k in keys) {
        final v = meta[k];
        if (v is num) return v.toInt();
        if (v is String) return int.tryParse(v) ?? fallback;
      }
      return fallback;
    }

    if (!meta.containsKey('page') && !meta.containsKey('limit')) return null;
    return PageMeta(
      page: read(['page'], 1),
      limit: read(['limit'], 10),
      total: read(['total', 'total_data'], 0),
      totalPages: read(['totalPages', 'total_page'], 1),
    );
  }
}

/// Envelope respons sukses:
/// `{ success, statusCode, message, data, meta }`.
class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.message,
    this.data,
    this.meta,
  });

  final int statusCode;
  final String message;

  /// `Map`, `List`, atau `null` tergantung endpoint.
  final Object? data;

  /// Meta mentah (mis. `total_saldo` di `/simpanan/saldo`).
  final Map<String, dynamic>? meta;

  PageMeta? get page => PageMeta.tryParse(meta);

  Map<String, dynamic> get dataMap =>
      data is Map ? Map<String, dynamic>.from(data as Map) : <String, dynamic>{};

  List<Map<String, dynamic>> get dataList => data is List
      ? [
          for (final e in data as List)
            if (e is Map) Map<String, dynamic>.from(e),
        ]
      : <Map<String, dynamic>>[];

  factory ApiResponse.fromJson(int statusCode, Object? json) {
    final map = json is Map ? json : const {};
    final meta = map['meta'];
    return ApiResponse(
      statusCode: statusCode,
      message: '${map['message'] ?? ''}',
      data: map['data'],
      meta: meta is Map ? Map<String, dynamic>.from(meta) : null,
    );
  }
}
