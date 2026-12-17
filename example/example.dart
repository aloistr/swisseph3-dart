// Example of the swisseph3 package: positions, houses and a parallel
// calculation in two isolates, each with its own Ephemeris.
// Run: dart run example/example.dart
import 'dart:isolate';
import 'package:swisseph3/swisseph3.dart';

// Moon longitude for one date, computed in its own isolate and context
double moonInIsolate(double jdUt) {
  final e = Ephemeris();
  final lon = e.calcUt(jdUt, SE_MOON, SEFLG_SWIEPH).xx[0];
  e.dispose();
  return lon;
}

Future<void> main() async {
  print('Swiss Ephemeris ${version()}');
  final jd = julday(2000, 1, 1, 12.0);
  final eph = Ephemeris();
  // planets Sun .. Pluto
  for (var body = SE_SUN; body <= SE_PLUTO; body++) {
    final c = eph.calcUt(jd, body, SEFLG_SWIEPH | SEFLG_SPEED);
    print('${eph.getPlanetName(body).padRight(8)} ${c.xx[0].toStringAsFixed(7)}');
  }
  // Placidus houses for Zurich (latitude 47.38 N, longitude 8.55 E)
  final h = eph.houses(jd, 47.38, 8.55, 'P');
  print('Ascendant ${h.ascmc[SE_ASC].toStringAsFixed(7)}  MC ${h.ascmc[SE_MC].toStringAsFixed(7)}');
  // sidereal: a second context with its own setting, the first stays tropical
  final sid = Ephemeris()..setSidMode(SE_SIDM_LAHIRI);
  print('Sun sidereal (Lahiri) ${sid.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SIDEREAL).xx[0].toStringAsFixed(7)}');
  // next lunar eclipse
  final ecl = eph.lunEclipseWhen(jd, SEFLG_SWIEPH);
  final d = revjul(ecl.tret[0]);
  print('next lunar eclipse ${d.day}.${d.month}.${d.year}');
  // two isolates in parallel, each with its own context
  final r = await Future.wait([Isolate.run(() => moonInIsolate(jd)), Isolate.run(() => moonInIsolate(jd + 1))]);
  print('Moon in two isolates: ${r[0].toStringAsFixed(7)} ${r[1].toStringAsFixed(7)}');
  eph.dispose();
  sid.dispose();
}
