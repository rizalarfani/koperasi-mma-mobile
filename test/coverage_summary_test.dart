import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/coverage_summary.dart';

/// Satu rekaman lcov; [hits] = jumlah eksekusi untuk baris 1, 2, 3, ...
String _rec(String path, List<int> hits) => [
      'SF:$path',
      for (var i = 0; i < hits.length; i++) 'DA:${i + 1},${hits[i]}',
      'LF:${hits.length}',
      'LH:${hits.where((h) => h > 0).length}',
      'end_of_record',
    ].join('\n');

const _service = 'lib/app/services/a_service.dart';
const _controller = 'lib/app/modules/login/controllers/login_controller.dart';
const _network = 'lib/app/data/network/api_client.dart';

/// service 2/4 (50%), controller 0/12 (0%), network 10/10 (100%) → 12/26.
String _lcov() => [
      _rec(_service, [3, 0, 1, 0]),
      _rec(_controller, List.filled(12, 0)),
      _rec(_network, List.filled(10, 2)),
      _rec('test/bukan_lib.dart', [1]), // harus diabaikan
    ].join('\n');

void main() {
  group('parseLcov', () {
    test('hanya file di lib/; baris dan jumlah eksekusi terbaca', () {
      final files = parseLcov(_lcov());
      expect(files.map((f) => f.path), [_service, _controller, _network]);

      final service = files.first;
      expect(service.found, 4);
      expect(service.hit, 2);
      expect(service.percent, 50);
      expect(service.uncovered, [2, 4]);
    });

    test('rekaman ganda untuk file yang sama digabung (jumlah eksekusi dijumlahkan)', () {
      final files = parseLcov([
        _rec(_service, [1, 0, 0]),
        _rec(_service, [0, 2, 0]),
      ].join('\n'));
      expect(files, hasLength(1));
      expect(files.single.hits, {1: 1, 2: 2, 3: 0});
      expect(files.single.uncovered, [3]);
    });

    test('baris rusak, CRLF, dan isi kosong tidak membuat crash', () {
      expect(parseLcov(''), isEmpty);
      final files = parseLcov('SF:lib/a.dart\r\nDA:abc,1\r\nDA:5\r\nDA:7,x\r\nDA:9,4\r\nend_of_record\r\n');
      expect(files.single.hits, {9: 4});
    });

    test('file tanpa baris eksekusi dianggap 100% (tidak membagi nol)', () {
      final f = FileCoverage('lib/a.dart');
      expect(f.found, 0);
      expect(f.percent, 100);
    });
  });

  group('layerOf', () {
    test('memetakan path ke lapisan arsitektur', () {
      expect(layerOf('lib/app/services/auth_service.dart'), 'services');
      expect(layerOf('lib/app/data/network/api_client.dart'), 'data/network');
      expect(layerOf('lib/app/data/local/session_storage.dart'), 'data/local');
      expect(layerOf('lib/app/core/errors/api_exception.dart'), 'core/errors');
      expect(layerOf('lib/app/core/components/quick_button.dart'), 'core/components');
      expect(layerOf('lib/app/config/app_config.dart'), 'config');
      expect(layerOf('lib/app/routes/app_pages.dart'), 'routes');
    });

    test('modul dipecah per jenis file; widget di dalam views ikut views', () {
      expect(layerOf(_controller), 'modules/controllers');
      expect(layerOf('lib/app/modules/register/dto/register_dto.dart'), 'modules/dto');
      expect(layerOf('lib/app/modules/home/models/home_banner.dart'), 'modules/models');
      expect(layerOf('lib/app/modules/home/views/home_view.dart'), 'modules/views');
      expect(layerOf('lib/app/modules/home/views/widgets/home_banner_carousel.dart'), 'modules/views');
      expect(layerOf('lib/app/modules/register/utils/registration_guard.dart'), 'modules/utils');
      expect(layerOf('lib/app/modules/x.dart'), 'modules (lainnya)');
    });

    test('di luar lib/app/ atau tidak dikenal → lainnya', () {
      expect(layerOf('lib/main.dart'), 'lib (lainnya)');
      expect(layerOf('lib/app/asing/x.dart'), 'lib (lainnya)');
    });
  });

  group('formatRanges', () {
    test('rentang berurutan diringkas', () {
      expect(formatRanges([]), '');
      expect(formatRanges([5]), '5');
      expect(formatRanges([1, 2, 3]), '1-3');
      expect(formatRanges([1, 2, 3, 7, 9, 10]), '1-3, 7, 9-10');
    });
  });

  group('summarize', () {
    final files = parseLcov(_lcov());

    test('total dan baris per lapisan, lapisan terendah di atas', () {
      final text = summarize(files);

      expect(text, contains('TOTAL (hanya file yang dimuat test): 12/26 baris = 46.2%  (3 file)'));
      final controllers = text.indexOf('modules/controllers');
      final services = text.indexOf('services');
      final network = text.indexOf('data/network');
      expect(controllers, lessThan(services));
      expect(services, lessThan(network));
      expect(RegExp(r'modules/controllers\s+1\s+12\s+0\s+0%').hasMatch(text), isTrue);
      expect(RegExp(r'data/network\s+1\s+10\s+10\s+100%').hasMatch(text), isTrue);
    });

    test('daftar file rendah hanya memuat file ≥ 10 baris dan di bawah ambang', () {
      final text = summarize(files);
      expect(text, contains('modules/login/controllers/login_controller.dart'));
      expect(text, isNot(contains('services/a_service.dart')), reason: 'hanya 4 baris');
      expect(text, isNot(contains('data/network/api_client.dart')), reason: '100%');
      expect(summarize([parseLcov(_rec(_network, List.filled(10, 1))).single]), contains('(tidak ada)'));
    });

    test('file lib/ yang tidak muncul di laporan didaftar bila sourceFiles diberikan', () {
      final text = summarize(files, sourceFiles: [_service, _controller, _network, 'lib/app/core/theme/app_colors.dart']);
      expect(text, contains('(1 dari 4)'));
      expect(text, contains('core/theme/app_colors.dart'));
      expect(summarize(files), isNot(contains('tidak muncul di laporan')));
    });
  });

  group('detail', () {
    final files = parseLcov(_lcov());

    test('menampilkan persen dan baris yang belum terliput', () {
      final text = detail(files, 'a_service');
      expect(text, contains('50%  2/4  services/a_service.dart'));
      expect(text, contains('belum terliput: baris 2, 4'));
    });

    test('file yang terliput penuh tidak punya baris "belum terliput"', () {
      expect(detail(files, 'api_client'), isNot(contains('belum terliput')));
    });

    test('tanpa kecocokan → kosong', () {
      expect(detail(files, 'tidak_ada'), isEmpty);
    });
  });

  group('run', () {
    late Directory dir;
    late String lcovPath;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('coverage_summary_test_');
      lcovPath = '${dir.path}/lcov.info';
      File(lcovPath).writeAsStringSync(_lcov());
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('ringkasan: kode 0 dan memuat total', () {
      final out = StringBuffer();
      expect(run(['--path=$lcovPath'], out: out, sourceFiles: const []), 0);
      expect(out.toString(), contains('= 46.2%'));
    });

    test('--file: kode 0 bila cocok, 1 bila tidak', () {
      final ok = StringBuffer();
      expect(run(['--path=$lcovPath', '--file=a_service'], out: ok), 0);
      expect(ok.toString(), contains('belum terliput: baris 2, 4'));

      final none = StringBuffer();
      expect(run(['--path=$lcovPath', '--file=zzz'], out: none), 1);
      expect(none.toString(), contains('Tidak ada file di laporan yang cocok dengan "zzz"'));
    });

    test('lcov tidak ada → kode 2 dengan petunjuk membuatnya', () {
      final out = StringBuffer();
      expect(run(['--path=${dir.path}/nope.info'], out: out), 2);
      expect(out.toString(), contains('flutter test --coverage'));
    });

    test('opsi tidak dikenal → kode 64; --help → kode 0', () {
      final bad = StringBuffer();
      expect(run(['--aneh'], out: bad), 64);
      expect(bad.toString(), contains('Opsi tidak dikenal: --aneh'));

      final help = StringBuffer();
      expect(run(['--help'], out: help), 0);
      expect(help.toString(), contains('Pemakaian:'));
    });
  });
}
