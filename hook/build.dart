// Build hook: compiles the Swiss Ephemeris 3 C library from csrc/ into the
// code asset package:swisseph3/src/bindings.g.dart (run by dart test, dart run,
// dart build; needs a C compiler on the build machine).
//
// csrc/ holds copies made by tool/import_se.sh (the C files of the SWEOBJ
// line of the SE3 makefile and their headers); every C file there is
// compiled. csrc/SE_SOURCE names the SE3 version and commit.
import 'dart:io';
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

// the C files of csrc/, sorted
List<String> sweSources(Uri csrc) {
  final names = [
    for (final f in Directory.fromUri(csrc).listSync())
      if (f is File && f.path.endsWith('.c')) f.uri.pathSegments.last,
  ]..sort();
  if (names.isEmpty) throw StateError('no C files in $csrc: run tool/import_se.sh');
  return names;
}

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    final csrc = input.packageRoot.resolve('csrc/');
    // a new import rewrites SE_SOURCE: rebuild
    output.dependencies.add(csrc.resolve('SE_SOURCE'));
    final isWindows = input.config.code.targetOS == OS.windows;
    final builder = CBuilder.library(
      name: 'swisseph3',
      assetName: 'src/bindings.g.dart',
      sources: [for (final f in sweSources(csrc)) 'csrc/$f'],
      includes: ['csrc'],
      defines: {
        // swephexp.h: MAKE_DLL adds __declspec(dllexport) (and __stdcall,
        // which only 32-bit Windows uses). Windows build not tested yet.
        if (isWindows) 'MAKE_DLL': null,
      },
      libraries: [if (!isWindows) 'm'],
    );
    await builder.run(input: input, output: output);
  });
}
