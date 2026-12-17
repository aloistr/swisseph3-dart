// Runs example/chart_example.dart (the Swiss Ephemeris birth chart,
// 1997-09-30 14:00 UT, Zollikon) and compares its output with
// test/data/chart_example.txt, a copy of the reference output of
// chart_example.py of pyswisseph3 and chart_example.js of the Node.js
// package swisseph3 (nse3dev test/chart_example.txt, 17-dec-2026).
//
// The comparison is exact: the example rounds longitudes to 1 arcsec and
// orbs to 0.01 degree; the nse3 test notes that no printed value lies
// within 0.04 arcsec or 0.000005 degree of a rounding boundary.
//
// EPHE_PATH is an empty temporary directory, so the planets come from the
// ephemeris compiled into the library. SE_EPHE_PATH is removed from the
// environment, because the C library would take it instead.
// The example writes UTF-8 (degree sign); decode it as such, not with the
// system code page (Windows CI run 50098125455 showed 'Â°').
import 'dart:convert';
import 'dart:io';
import 'package:test/test.dart';

void main() {
  test('example/chart_example.dart prints the reference chart', () async {
    final empty = Directory.systemTemp.createTempSync('swisseph3_chart');
    try {
      final env = Map.of(Platform.environment)
        ..remove('SE_EPHE_PATH')
        ..['EPHE_PATH'] = empty.path;
      final r = await Process.run(Platform.resolvedExecutable, ['run', 'example/chart_example.dart'],
          environment: env, includeParentEnvironment: false, stdoutEncoding: utf8, stderrEncoding: utf8);
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
      final expected = File('test/data/chart_example.txt').readAsStringSync();
      // on Windows git may check out the reference file with CRLF line ends
      expect((r.stdout as String).replaceAll('\r\n', '\n'), expected.replaceAll('\r\n', '\n'));
    } finally {
      empty.deleteSync(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
