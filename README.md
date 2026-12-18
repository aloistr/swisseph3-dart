# swisseph3

Dart binding for the Swiss Ephemeris 3 C library of Astrodienst AG,
version 3.02.00.

The Swiss Ephemeris computes the positions of the planets and the houses
for astrological charts. Its ephemeris is based on the JPL ephemeris
DE441 (manual 2.1).

API documentation: <https://www.astro.com/swisseph/bindings/dart/>
(also on pub.dev). All Swiss Ephemeris bindings:
<https://www.astro.com/swisseph/bindings/>

## A chart: planets and houses

Geocentric, tropical positions and Placidus houses:

```dart
import 'package:swisseph3/swisseph3.dart';

void main() {
  final jd = julday(2000, 1, 1, 12.0);        // 1 Jan 2000, 12:00 UT
  final eph = Ephemeris();
  final sun = eph.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SPEED);
  print('Sun ${sun.xx[0]}');                  // 280.3689185...
  final h = eph.houses(jd, 47.38, 8.55, 'P'); // Placidus, Zurich
  print('Ascendant ${h.ascmc[SE_ASC]}');      // 36.8082245...
  print('house 2 ${h.cusps[2]}');             // 67.7823310...
  eph.dispose();
}
```

- `calcUt(jd, body, flags)` returns `xx`: `xx[0]` longitude, `xx[1]`
  latitude, `xx[2]` distance in AU, `xx[3]` speed in longitude in degrees
  per day (negative: retrograde). `SEFLG_SPEED` is needed for the speed.
- `houses(jd, latitude, longitude, system)` returns `cusps` and `ascmc`.
  `cusps[1]` is house 1 .. `cusps[12]` house 12, as in the C library;
  `cusps[0]` is 0. `ascmc[SE_ASC]` is the Ascendant, `ascmc[SE_MC]` the
  MC. The house system is one letter: 'P' Placidus, 'K' Koch, 'W' whole
  sign, 'E' equal, ... (manual 15.4). At polar latitudes, where a system
  cannot be computed, Porphyry houses are returned with
  `porphyryFallback` set.
- `julday(year, month, day, hour)` takes the time in UT (Universal
  Time), Gregorian calendar.

`example/example.dart` prints all bodies listed below and the twelve
houses. `example/chart_example.dart` computes a natal chart (planets,
houses, aspects) for a date, a time in UTC and a place given on the
command line:

```
dart run example/chart_example.dart 1997-09-30 14:00 47n20 8e35 "Zollikon, Switzerland"
```

No ephemeris files are needed for this: the data for 1200 CE to 2400 CE
are built into the library (manual 2.1).

## Planets and asteroids

Built into the library, no files needed:

| Bodies | Constants |
|---|---|
| Sun, Moon, Mercury .. Pluto | `SE_SUN`, `SE_MOON`, `SE_MERCURY`, `SE_VENUS`, `SE_MARS`, `SE_JUPITER`, `SE_SATURN`, `SE_URANUS`, `SE_NEPTUNE`, `SE_PLUTO` |
| lunar nodes, lunar apogee | `SE_MEAN_NODE`, `SE_TRUE_NODE`, `SE_MEAN_APOG` |
| asteroids | `SE_CHIRON`, `SE_PHOLUS`, `SE_CERES`, `SE_PALLAS`, `SE_JUNO`, `SE_VESTA` |

The built-in asteroids have their own time ranges (manual 2.1): Chiron
675 CE to 4650 CE; the others cover all of 1200 CE to 2400 CE.

All other asteroids need an ephemeris file per asteroid, which you
download and put into the ephemeris path. Which files exist and where
they go:

- general documentation, chapter 2.3 Asteroids:
  <https://www.astro.com/swisseph/swisseph3.htm#asteroids>
- programmer's manual, chapter 3.2.1 Additional asteroids:
  <https://www.astro.com/swisseph/swephprg3.htm#additional-asteroids-comets-interstellar-objects>

## Requirements

- Dart SDK 3.12 or later. Plain Dart package; no Flutter needed.
- A C compiler on the build machine: the package compiles the Swiss
  Ephemeris C sources with a Dart build hook (`hook/build.dart`) at
  `dart run`, `dart test` or `dart build`.

Tested on Linux (x86-64, arm64), macOS (arm64) and Windows (x86-64).

## Using the API

- `Ephemeris()` creates a context with the default ephemeris path;
  `Ephemeris(ephePath: '/path/to/ephe')` sets another one. `dispose()`
  frees it; if it is not called, a native finalizer frees it when the
  object is garbage collected.
- Errors of the C library are thrown as `SweException` (code and
  message).
- Constants keep their C names: `SE_SUN`, `SEFLG_SPEED`, `SE_ASC`, ...
- The methods have the names of the C functions without `swe_ctx_`, in
  lowerCamelCase: `swe_ctx_calc_ut` is `calcUt`. `swe_ctx_houses_ex` is
  `houses`. Functions without state are top-level, with the C name
  without `swe_`: `julday`, `revjul`, `degnorm`, `houseName`, `version`,
  ...

Every method is documented in the API reference. The full description
of the C library is the programmer's manual:
<https://www.astro.com/swisseph/swephprg3.htm>

## Thread-safe by design

Every `Ephemeris` object owns its own C context (`swe_ctx`, manual
chapter 20) with its own settings, open files and caches. The settings
of one object never change the results of another. For parallel work,
every isolate creates its own `Ephemeris`; no locks are needed. The
stateful C functions without context are not offered.

An `Ephemeris` must not be used by two threads at the same time (manual
20.3). A Dart object belongs to the isolate that created it, so this rule
holds as long as the object is not shared through native code.

## Other functions

The package contains all functions of the C library (all 79 context
functions and the 28 functions without state, manual 20.2), also those
that most charts do not need, for example:

- sidereal positions (`setSidMode`, `SEFLG_SIDEREAL`), topocentric
  positions (`setTopo`, `SEFLG_TOPOCTR`), heliocentric positions
  (`SEFLG_HELCTR`);
- house cusp speeds (`housesEx2`);
- fixed stars, eclipses and occultations, risings and settings,
  heliacal events and visibility, crossings, orbital elements;
- time conversions (`utcToJd`, `deltat`, `sidtime`).

They are described in the API reference and the programmer's manual.

## Ephemeris files

The built-in data cover 1200 CE to 2400 CE (manual 2.1), together with
built-in copies of the fixed star file `sefstars.txt` and of
`seorbel.txt` (fictitious bodies). For other dates, or for other
asteroids, put the ephemeris files into a directory and pass it as
`ephePath`. A file of the same name in the ephemeris path overrides the
built-in data. If the environment variable `SE_EPHE_PATH` is set, the C
library uses it instead of `ephePath` (manual 2.2).

## Versions

The package version is the version of the Swiss Ephemeris it contains:
package 3.2.0 contains Swiss Ephemeris 3.02.00.

## License

As the Swiss Ephemeris: dual license, either the GNU Affero General
Public License (AGPL) or the Swiss Ephemeris Professional License. See
the file `LICENSE`.
