A chart with the usual planets and houses: geocentric, tropical (the
defaults). No ephemeris files are needed for 1200 CE to 2400 CE: the data
are built into the library.

```dart
import 'package:swisseph3/swisseph3.dart';

const signs = ['Ari', 'Tau', 'Gem', 'Cnc', 'Leo', 'Vir',
               'Lib', 'Sco', 'Sgr', 'Cap', 'Aqr', 'Psc'];

void main() {
  // birth time in UT (Universal Time): 1 Jan 2000, 12:00 UT
  final jd = julday(2000, 1, 1, 12.0);
  final eph = Ephemeris();
  for (final body in [SE_SUN, SE_MOON, SE_MERCURY, SE_VENUS, SE_MARS,
      SE_JUPITER, SE_SATURN, SE_URANUS, SE_NEPTUNE, SE_PLUTO,
      SE_MEAN_NODE, SE_CHIRON]) {
    final c = eph.calcUt(jd, body, SEFLG_SWIEPH | SEFLG_SPEED);
    final lon = c.xx[0];                    // ecliptic longitude
    final retro = c.xx[3] < 0 ? ' R' : '';  // speed < 0: retrograde
    print('${eph.getPlanetName(body)} '
        '${(lon % 30).toStringAsFixed(2)} ${signs[lon ~/ 30]}$retro');
  }
  // Placidus houses for Zurich, latitude 47.38 N, longitude 8.55 E
  final h = eph.houses(jd, 47.38, 8.55, 'P');
  print('Ascendant ${h.ascmc[SE_ASC]}  MC ${h.ascmc[SE_MC]}');
  for (var i = 1; i <= 12; i++) {
    print('house $i ${h.cusps[i]}');        // cusps[1] = house 1
  }
  eph.dispose();
}
```

- [`julday`](../swisseph3/julday.html) converts a date and a time in UT to a Julian day number;
  [`revjul`](../swisseph3/revjul.html) converts back. For a clock time in a time zone see "More".
- [`Ephemeris.calcUt`](../swisseph3/Ephemeris/calcUt.html) returns a [`Calc`](../swisseph3/Calc-class.html): `xx[0]` longitude, `xx[1]`
  latitude, `xx[2]` distance in AU, `xx[3]` speed in longitude in
  degrees per day (negative: retrograde; needs `SEFLG_SPEED`).
- [`EphemerisHouses.houses`](../swisseph3/EphemerisHouses/houses.html) returns [`Houses`](../swisseph3/Houses-class.html): `cusps[1]` is house 1 ..
  `cusps[12]` house 12, as in the C library (`cusps[0]` is 0);
  `ascmc[SE_ASC]` the Ascendant, `ascmc[SE_MC]` the MC. The house system
  is one letter: 'P' Placidus, 'K' Koch, 'O' Porphyry, 'R'
  Regiomontanus, 'C' Campanus, 'E' equal, 'W' whole sign
  (manual swephprg3 15.4; [`houseName`](../swisseph3/houseName.html) gives the name).
- Errors of the C library are thrown as [`SweException`](../swisseph3/SweException-class.html).

The same program with all built-in bodies is `example/example.dart`; a
natal chart with aspects from the command line is
`example/chart_example.dart`.
