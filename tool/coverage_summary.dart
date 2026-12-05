// Meringkas coverage dari `coverage/lcov.info` per lapisan arsitektur.
//
//   flutter test --coverage
//   dart tool/coverage_summary.dart                    # ringkasan per lapisan
//   dart tool/coverage_summary.dart --file=register_   # baris yang belum terliput
//   dart tool/coverage_summary.dart --path=x/lcov.info # lokasi lcov lain
//
// Dart murni: tidak butuh `lcov`/`genhtml` maupun paket tambahan.
// Catatan: Flutter hanya menghitung file yang di-import oleh test; file yang
// tidak pernah dimuat tampil di bagian tersendiri, bukan sebagai 0%.
import 'dart:io';

/// Coverage satu file: nomor baris yang dapat dieksekusi → jumlah eksekusi.
class FileCoverage {
  FileCoverage(this.path);

  final String path;
  final Map<int, int> hits = {};

  int get found => hits.length;
  int get hit => hits.values.where((h) => h > 0).length;
  double get percent => found == 0 ? 100 : 100 * hit / found;

  /// Nomor baris yang tidak pernah dijalankan, berurutan.
  List<int> get uncovered =>
      hits.entries.where((e) => e.value == 0).map((e) => e.key).toList()..sort();
}

/// Membaca isi `lcov.info`. Hanya file di `lib/` yang dipakai; rekaman ganda
/// untuk file yang sama digabung.
List<FileCoverage> parseLcov(String content) {
  final byPath = <String, FileCoverage>{};
  FileCoverage? current;
  for (final raw in content.split('\n')) {
    final line = raw.trim();
    if (line.startsWith('SF:')) {
      final path = line.substring(3).replaceAll('\\', '/');
      current = byPath.putIfAbsent(path, () => FileCoverage(path));
    } else if (line.startsWith('DA:') && current != null) {
      final parts = line.substring(3).split(',');
      final no = int.tryParse(parts[0]);
      final count = parts.length > 1 ? int.tryParse(parts[1]) : null;
      if (no != null && count != null) {
        current.hits[no] = (current.hits[no] ?? 0) + count;
      }
    } else if (line == 'end_of_record') {
      current = null;
    }
  }
  return byPath.values.where((f) => f.path.startsWith('lib/')).toList();
}

const _layerPrefixes = [
  'core/components',
  'core/utils',
  'core/theme',
  'core/constants',
  'core/errors',
  'data/network',
  'data/local',
  'services',
  'routes',
  'config',
];

/// Lapisan arsitektur sebuah file (lihat `AGENTS.md`), mis. `services`,
/// `modules/controllers`, `data/network`.
String layerOf(String path) {
  const root = 'lib/app/';
  if (!path.startsWith(root)) return 'lib (lainnya)';
  final rel = path.substring(root.length);
  if (rel.startsWith('modules/')) {
    final parts = rel.split('/'); // modules/<fitur>/<jenis>/...
    return parts.length > 3 ? 'modules/${parts[2]}' : 'modules (lainnya)';
  }
  for (final prefix in _layerPrefixes) {
    if (rel.startsWith(prefix)) return prefix;
  }
  return 'lib (lainnya)';
}

/// `[1,2,3,7,9,10]` → `1-3, 7, 9-10`.
String formatRanges(List<int> lines) {
  if (lines.isEmpty) return '';
  final out = <String>[];
  var start = lines.first;
  var prev = lines.first;
  void flush() => out.add(start == prev ? '$start' : '$start-$prev');
  for (final n in lines.skip(1)) {
    if (n == prev + 1) {
      prev = n;
      continue;
    }
    flush();
    start = prev = n;
  }
  flush();
  return out.join(', ');
}

String _pct(double v, [int digits = 0]) => '${v.toStringAsFixed(digits)}%';

/// Ringkasan: total, tabel per lapisan, file terendah, dan file yang tidak
/// pernah dimuat test ([sourceFiles] = semua file `lib/` yang ada).
String summarize(
  List<FileCoverage> files, {
  List<String> sourceFiles = const [],
  int lowestCount = 15,
  double lowBelow = 60,
  int minLines = 10,
}) {
  final b = StringBuffer();
  final found = files.fold<int>(0, (s, f) => s + f.found);
  final hit = files.fold<int>(0, (s, f) => s + f.hit);
  final total = found == 0 ? 0.0 : 100 * hit / found;
  b.writeln('TOTAL (hanya file yang dimuat test): $hit/$found baris = ${_pct(total, 1)}  (${files.length} file)');
  b.writeln();

  final layers = <String, List<FileCoverage>>{};
  for (final f in files) {
    layers.putIfAbsent(layerOf(f.path), () => []).add(f);
  }
  double layerPct(List<FileCoverage> l) {
    final lf = l.fold<int>(0, (s, f) => s + f.found);
    final lh = l.fold<int>(0, (s, f) => s + f.hit);
    return lf == 0 ? 100 : 100 * lh / lf;
  }

  b.writeln('${'lapisan'.padRight(22)}${'file'.padLeft(5)}${'baris'.padLeft(8)}${'terliput'.padLeft(10)}${'%'.padLeft(7)}');
  final ordered = layers.entries.toList()
    ..sort((a, c) => layerPct(a.value).compareTo(layerPct(c.value)));
  for (final e in ordered) {
    final lf = e.value.fold<int>(0, (s, f) => s + f.found);
    final lh = e.value.fold<int>(0, (s, f) => s + f.hit);
    b.writeln('${e.key.padRight(22)}${'${e.value.length}'.padLeft(5)}${'$lf'.padLeft(8)}${'$lh'.padLeft(10)}${_pct(layerPct(e.value)).padLeft(7)}');
  }

  final low = files.where((f) => f.found >= minLines && f.percent < lowBelow).toList()
    ..sort((a, c) => a.percent.compareTo(c.percent));
  b.writeln();
  b.writeln('File dengan coverage terendah (≥ $minLines baris, di bawah ${_pct(lowBelow)}):');
  if (low.isEmpty) b.writeln('  (tidak ada)');
  for (final f in low.take(lowestCount)) {
    b.writeln('  ${_pct(f.percent).padLeft(4)}  ${f.hit}/${f.found}  ${f.path.replaceFirst('lib/app/', '')}');
  }

  final loaded = files.map((f) => f.path).toSet();
  final unloaded = sourceFiles.where((p) => !loaded.contains(p)).toList()..sort();
  if (sourceFiles.isNotEmpty) {
    b.writeln();
    b.writeln('File lib/ yang tidak muncul di laporan (${unloaded.length} dari ${sourceFiles.length}):');
    b.writeln('  tidak pernah dimuat test, atau hanya berisi konstanta tanpa baris yang dieksekusi.');
    for (final p in unloaded) {
      b.writeln('  ${p.replaceFirst('lib/app/', '')}');
    }
  }
  return b.toString();
}

/// Rincian per file yang path-nya memuat [query], termasuk baris yang belum
/// terliput. Kosong bila tidak ada yang cocok.
String detail(List<FileCoverage> files, String query) {
  final matches = files.where((f) => f.path.contains(query)).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final b = StringBuffer();
  for (final f in matches) {
    b.writeln('${_pct(f.percent).padLeft(4)}  ${f.hit}/${f.found}  ${f.path.replaceFirst('lib/app/', '')}');
    final missing = formatRanges(f.uncovered);
    if (missing.isNotEmpty) b.writeln('      belum terliput: baris $missing');
  }
  return b.toString();
}

const _usage = '''
Pemakaian: dart tool/coverage_summary.dart [opsi]
  --path=<lcov.info>   lokasi lcov (bawaan: coverage/lcov.info)
  --file=<teks>        rincian file yang path-nya memuat teks itu, beserta baris
                       yang belum terliput
  -h, --help           tampilkan bantuan
Buat datanya dulu dengan: flutter test --coverage''';

/// Kode keluar: 0 sukses, 1 `--file` tidak cocok, 2 lcov tidak ada, 64 opsi salah.
int run(List<String> args, {StringSink? out, List<String>? sourceFiles}) {
  final sink = out ?? stdout;
  var path = 'coverage/lcov.info';
  String? query;
  for (final a in args) {
    if (a == '-h' || a == '--help') {
      sink.writeln(_usage);
      return 0;
    } else if (a.startsWith('--path=')) {
      path = a.substring('--path='.length);
    } else if (a.startsWith('--file=')) {
      query = a.substring('--file='.length);
    } else {
      sink.writeln('Opsi tidak dikenal: $a\n$_usage');
      return 64;
    }
  }

  final file = File(path);
  if (!file.existsSync()) {
    sink.writeln('Tidak menemukan $path. Jalankan dulu: flutter test --coverage');
    return 2;
  }
  final files = parseLcov(file.readAsStringSync());

  if (query != null) {
    final text = detail(files, query);
    if (text.isEmpty) {
      sink.writeln('Tidak ada file di laporan yang cocok dengan "$query" '
          '(mungkin belum pernah dimuat test).');
      return 1;
    }
    sink.write(text);
    return 0;
  }

  final sources = sourceFiles ??
      (Directory('lib').existsSync()
          ? Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .map((f) => f.path.replaceAll('\\', '/'))
              .where((p) => p.endsWith('.dart'))
              .toList()
          : <String>[]);
  sink.write(summarize(files, sourceFiles: sources));
  return 0;
}

void main(List<String> args) {
  exitCode = run(args);
}
