// Example of the swisseph3 package: the positions and houses of a chart,
// geocentric and tropical. No ephemeris files are needed for 1200 CE to
// 2400 CE: the planets, the lunar nodes and apogee, Chiron, Pholus,
// Ceres, Pallas, Juno and Vesta are built into the library.
// Run: dart run example/example.dart
import 'package:swisseph3/swisseph3.dart';

const bodies = [
  SE_SUN, SE_MOON, SE_MERCURY, SE_VENUS, SE_MARS, SE_JUPITER, //
  SE_SATURN, SE_URANUS, SE_NEPTUNE, SE_PLUTO,
  SE_MEAN_NODE, SE_TRUE_NODE, SE_MEAN_APOG,
  SE_CHIRON, SE_PHOLUS, SE_CERES, SE_PALLAS, SE_JUNO, SE_VESTA,
];

void main() {
  // 1 Jan 2000, 12:00 UT
  final jd = julday(2000, 1, 1, 12.0);
  final eph = Ephemeris();
  for (final body in bodies) {
    final c = eph.calcUt(jd, body, SEFLG_SWIEPH | SEFLG_SPEED);
    // xx[0] longitude, xx[1] latitude, xx[3] speed in longitude (deg/day)
    final retro = c.xx[3] < 0 ? ' R' : '';
    print('${eph.getPlanetName(body).padRight(12)} ${c.xx[0].toStringAsFixed(7)}$retro');
  }
  // Placidus houses for Zurich (latitude 47.38 N, longitude 8.55 E);
  // cusps[1] is house 1 .. cusps[12] house 12
  final h = eph.houses(jd, 47.38, 8.55, 'P');
  print('Ascendant    ${h.ascmc[SE_ASC].toStringAsFixed(7)}');
  print('MC           ${h.ascmc[SE_MC].toStringAsFixed(7)}');
  for (var i = 1; i <= 12; i++) {
    print('house ${i.toString().padLeft(2)}     ${h.cusps[i].toStringAsFixed(7)}');
  }
  eph.dispose();
}
