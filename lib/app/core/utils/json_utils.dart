// Pembaca JSON yang aman terhadap `null`, field hilang, atau tipe yang
// tidak sesuai (mis. angka dikirim sebagai string). Tidak pernah melempar
// exception; nilai yang tidak bisa dibaca menjadi `null`.
//
// Dipakai oleh semua `fromJson` model agar perubahan kecil di backend tidak
// membuat aplikasi crash.

// Teks tidak kosong. Spasi saja dianggap kosong (`null`). Angka/bool diubah
// menjadi teks.
String? asString(Object? v) {
  if (v == null || v is Map || v is List) return null;
  final s = '$v'.trim();
  return s.isEmpty ? null : s;
}

// Menerima `true/false`, `1/0`, `"true"/"false"`, `"1"/"0"`.
bool? asBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    switch (v.trim().toLowerCase()) {
      case 'true' || '1':
        return true;
      case 'false' || '0':
        return false;
    }
  }
  return null;
}

int? asInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? double.tryParse(v.trim())?.toInt();
  return null;
}

double? asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

// Mengerti `"2026-09-27 19:00:52"` (format server) maupun ISO-8601
// (`"2026-10-08T02:10:24.681Z"`).
DateTime? asDateTime(Object? v) {
  final s = asString(v);
  return s == null ? null : DateTime.tryParse(s);
}

Map<String, dynamic>? asMap(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

// Elemen yang bukan objek dibuang.
List<Map<String, dynamic>> asMapList(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : <Map<String, dynamic>>[];
