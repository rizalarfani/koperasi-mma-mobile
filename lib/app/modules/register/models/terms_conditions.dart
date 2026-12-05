import '../../../core/utils/json_utils.dart';

/// Satu bagian syarat & ketentuan (judul + isi) untuk ditampilkan di sheet.
class TermsSection {
  final String title;
  final String body;

  const TermsSection(this.title, this.body);
}

/// Syarat & ketentuan dari `GET /terms-conditions/active`.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
class TermsConditions {
  const TermsConditions({
    this.uuid,
    this.title,
    this.content,
    this.version,
    this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String? uuid;
  final String? title;

  /// Teks bergaya markdown: bagian diawali baris `### 1. Judul`.
  final String? content;
  final String? version;
  final bool? isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Isi dipecah per bagian; kosong bila server tidak mengirim isi.
  List<TermsSection> get sections =>
      parseSections(content, fallbackTitle: title);

  /// Syarat yang tidak punya isi tidak bisa disetujui pengguna.
  bool get hasContent => sections.isNotEmpty;

  factory TermsConditions.fromJson(Map<String, dynamic> json) =>
      TermsConditions(
        uuid: asString(json['uuid']),
        title: asString(json['title']),
        content: asString(json['content']),
        version: asString(json['version']),
        isActive: asBool(json['is_active']),
        createdAt: asDateTime(json['created_at']),
        updatedAt: asDateTime(json['updated_at']),
      );

  static final _header = RegExp(r'^\s{0,3}#{1,6}\s+(.*?)\s*#*\s*$');
  static final _leadingNumber = RegExp(r'^\d+[.)]\s*');

  /// Memecah [content] menjadi bagian-bagian berdasarkan baris `#`/`###`.
  ///
  /// - Nomor di depan judul (`1. Ketentuan Umum`) dibuang karena sheet
  ///   memberi nomor sendiri.
  /// - Tanpa baris judul sama sekali, seluruh isi menjadi satu bagian.
  /// - Isi kosong / `null` → daftar kosong.
  static List<TermsSection> parseSections(
    String? content, {
    String? fallbackTitle,
  }) {
    final text = content?.trim() ?? '';
    if (text.isEmpty) return const [];

    final defaultTitle = fallbackTitle ?? 'Syarat dan Ketentuan';
    final sections = <TermsSection>[];
    String? title;
    final body = <String>[];

    void flush() {
      final text = body.join('\n').trim();
      if (title != null || text.isNotEmpty) {
        sections.add(TermsSection(title ?? defaultTitle, text));
      }
      body.clear();
    }

    for (final line in text.split(RegExp(r'\r?\n'))) {
      final match = _header.firstMatch(line);
      if (match == null) {
        body.add(line);
        continue;
      }
      flush();
      final heading = (match.group(1) ?? '')
          .replaceFirst(_leadingNumber, '')
          .trim();
      title = heading.isEmpty ? defaultTitle : heading;
    }
    flush();
    return sections;
  }
}
