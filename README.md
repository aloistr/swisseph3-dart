# swisseph3

Dart binding for the Swiss Ephemeris 3 C library of Astrodienst AG,
version 3.02.00.

The Swiss Ephemeris computes positions of the planets, the Moon,
asteroids and fixed stars, houses, eclipses, risings and settings,
heliacal events and much more. Its ephemeris is based on the JPL
ephemeris DE441 and covers 13000 BCE to 17000 CE (manual 2.1).

## Thread-safe by design

Since version 3.01.00 the C library has *contexts*: each context
(`swe_ctx`) holds its own settings, open files and caches, independent of
all other contexts (programmer's manual, chapter 20). This package is
built on them:

- every `Ephemeris` object owns one context;
- the settings of one object (sidereal mode, topocentric position,
  ephemeris path, ...) never change the results of another;
- for parallel work, every isolate creates its own `Ephemeris`; no locks
  are needed;
- the stateful C functions without context are not offered at all; only
  the C functions that use no state (manual 20.2: `julday`, `revjul`,
  `degnorm`, `houseName`, `version`, ...) are plain Dart functions.

An `Ephemeris` must not be used by two threads at the same time (manual
20.3). A Dart object belongs to the isolate that created it, so this rule
holds as long as the object is not shared through native code.

## Requirements

- Dart SDK 3.11 or later. Plain Dart package; no Flutter needed.
- A C compiler on the build machine: the package compiles the Swiss
  Ephemeris C sources with a Dart build hook (`hook/build.dart`) at
  `dart run`, `dart test` or `dart build`.

Tested so far on Linux x86-64 only.

## Example

```dart
import 'package:swisseph3/swisseph3.dart';

void main() {
  final jd = julday(2000, 1, 1, 12.0);
  final eph = Ephemeris();
  final sun = eph.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SPEED);
  print('Sun ${sun.xx[0]}');                  // 280.3689185...
  final h = eph.houses(jd, 47.38, 8.55, 'P'); // Placidus, Zurich
  print('Ascendant ${h.ascmc[SE_ASC]}');      // 36.8082245...
  final sid = Ephemeris()..setSidMode(SE_SIDM_LAHIRI);
  print(sid.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SIDEREAL).xx[0]); // 256.5156960...
  eph.dispose();
  sid.dispose();
}
```

A longer example, with a calculation in two isolates, is in
`example/example.dart`. `example/chart_example.dart` computes a natal
chart (planets, Placidus houses, aspects) from a date, a time in UTC and
a place given on the command line; it is the Dart version of the chart
examples of the Python and Node.js packages and prints the same output:

```
dart run example/chart_example.dart 1997-09-30 14:00 47n20 8e35 "Zollikon, Switzerland"
```

## API

- `Ephemeris()` creates a context with the default ephemeris path;
  `Ephemeris(ephePath: '/path/to/ephe')` sets another one. `dispose()`
  frees the context; if it is not called, a native finalizer frees it
  when the object is garbage collected.
- The methods have the names of the C functions without `swe_ctx_`, in
  lowerCamelCase: `swe_ctx_calc_ut` is `calcUt`, `swe_ctx_sol_eclipse_when_glob`
  is `solEclipseWhenGlob`. All 79 context versions of the C functions
  (manual 20.2) are available. `swe_ctx_houses_ex` is `houses`,
  `swe_ctx_houses` is `housesPlain`.
- The 28 functions without state (manual 20.2) are top-level functions
  with the C name without `swe_`, in lowerCamelCase: `julday`, `revjul`,
  `dateConversion`, `utcTimeZone`, `degnorm`, `difdeg2n`, `cotrans`,
  `refrac`, `cs2degstr`, `getAyanamsaName`, `houseName`, `version`, ...
- Results are Dart objects or records (`Calc`, `Star`, `Houses`,
  `Eclipse`, `NodesApsides`, ...). Arrays have the length the manual
  documents.
- House cusps keep the numbering of the C library: `cusps[1]` is house 1
  .. `cusps[12]` house 12, `cusps[0]` is 0 (13 elements; 37 for the
  Gauquelin sectors 'G'). The same holds for the cusp speeds.
- Errors of the C library are thrown as `SweException` (code and
  message). Exceptions to this rule, as the manual describes them:
  house functions at polar latitudes return Porphyry houses with
  `porphyryFallback` set; `riseTrans` returns `null` for a circumpolar
  object; `visLimitMag` returns `retflag` -2 for an object below the
  horizon.
- Constants keep their C names: `SE_SUN`, `SEFLG_SPEED`, `SE_SIDM_LAHIRI`,
  `SE_ECL_TOTAL`, ...

The meaning of all parameters and results is described in the Swiss
Ephemeris programmer's manual:
<https://www.astro.com/swisseph/swephprg3.htm>

## Ephemeris files

The library has a built-in ephemeris from 1200 CE to 2400 CE (manual
2.1) and built-in copies of the fixed star file `sefstars.txt` and of
`seorbel.txt` (orbital elements of fictitious bodies). Without any files,
planets in this range, fixed stars and fictitious bodies work.

A file of the same name in the ephemeris path overrides the built-in
data, so you can add your own stars and fictitious bodies. For dates
outside 1200 CE to 2400 CE, or for asteroid files, put the ephemeris
files into a directory and pass it as `ephePath`. If the environment
variable `SE_EPHE_PATH` is set, the C library uses it instead of
`ephePath` (manual 2.2).

## Versions

The package version is the version of the Swiss Ephemeris it contains:
package 3.2.0 contains Swiss Ephemeris 3.02.00.

## License

As the Swiss Ephemeris: dual license, either the GNU Affero General
Public License (AGPL) or the Swiss Ephemeris Professional License. See
the file `LICENSE`.
