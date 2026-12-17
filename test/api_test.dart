// Tests of the safe API against swetest of SE 3.02.00 (swetest,
// run 16-dec-2026), date 1 Jan 2000 12h UT (JD 2451545.0):
//   swetest -b1.1.2000 -ut12 -p01 -fPlbsr -head
//     Sun 280.3689185 0.0002274 1.0194340 / Moon 223.3237512 5.1707405 12.0213246
//   swetest -b1.1.2000 -ut12 -p0 -house8.55,47.38,P -fPl -head
//     house 1 36.8082245, house 10 287.5388779, ARMC 289.0070724
//   swetest -b1.1.2000 -ut12 -house8.55,75,P -p -fPl -head
//     "House method Placidus failed, Porphyry calculated instead", house 1 332.1709553
//   swetest -b1.1.2000 -ut12 -p0 -sid1 -fPl -head      Sun 256.5156960
//   swetest -b1.1.2000 -ut12 -p0 -ay1 -head            Lahiri 23 51'11.6009"
//   swetest -b1.1.2000 -ut12 -pf -xfAldebaran -fPl -head   Aldebaran,alTau 69.7903173
import 'dart:isolate';
import 'package:swisseph3/swisseph3.dart';
import 'package:test/test.dart';

const tol = 1e-6; // swetest prints 7 decimals
const jd = 2451545.0;
Matcher near(double b) => closeTo(b, tol);

// Moon longitude for 7 dates in one isolate, with its own context
List<double> moonSeries(bool sidereal) {
  final e = Ephemeris();
  if (sidereal) e.setSidMode(SE_SIDM_LAHIRI);
  final f = SEFLG_SWIEPH | SEFLG_SPEED | (sidereal ? SEFLG_SIDEREAL : 0);
  final out = <double>[];
  for (var k = 0; k < 500; k++) {
    // vary the date so that the caches are really used
    final x = e.calcUt(jd + k % 7, SE_MOON, f).xx[0];
    if (k < 7) out.add(x);
  }
  e.dispose();
  return out;
}

void main() {
  test('version and dates', () {
    expect(version(), '3.02.00');
    expect(julday(2000, 1, 1, 12.0), jd);
    final d = revjul(jd);
    expect((d.year, d.month, d.day, d.hour), (2000, 1, 1, 12.0));
    // swephlib.c: monday = 0 ... sunday = 6; 1 Jan 2000 was a Saturday
    expect(dayOfWeek(jd), 5);
    expect(degnorm(-10.0), near(350.0));
    expect(houseName('P'), 'Placidus');
  });
  test('calcUt Sun and Moon', () {
    final e = Ephemeris();
    const f = SEFLG_SWIEPH | SEFLG_SPEED;
    final sun = e.calcUt(jd, SE_SUN, f);
    expect(sun.xx[0], near(280.3689185));
    expect(sun.xx[1], near(0.0002274));
    expect(sun.xx[3], near(1.0194340));
    final moon = e.calcUt(jd, SE_MOON, f);
    expect(moon.xx[0], near(223.3237512));
    expect(moon.xx[1], near(5.1707405));
    expect(moon.xx[3], near(12.0213246));
    expect(e.getPlanetName(SE_MOON), 'Moon');
    e.dispose();
  });
  test('error for a bad body', () {
    final e = Ephemeris();
    expect(() => e.calcUt(jd, 99999999, 0),
        throwsA(isA<SweException>().having((x) => x.code, 'code', lessThan(0)).having((x) => x.message, 'message', isNotEmpty)));
  });
  test('houses Placidus and polar fallback', () {
    final e = Ephemeris();
    final h = e.houses(jd, 47.38, 8.55, 'P');
    expect(h.cusps.length, 13); // C numbering: cusps[1] = house 1
    expect(h.cusps[0], 0.0);
    expect(h.porphyryFallback, isFalse);
    expect(h.cusps[1], near(36.8082245));
    expect(h.cusps[10], near(287.5388779));
    expect(h.ascmc[SE_ASC], near(36.8082245));
    expect(h.ascmc[SE_MC], near(287.5388779));
    expect(h.ascmc[SE_ARMC], near(289.0070724));
    final polar = e.houses(jd, 75.0, 8.55, 'P');
    expect(polar.porphyryFallback, isTrue);
    expect(polar.cusps[1], near(332.1709553));
    expect(e.houses(jd, 47.38, 8.55, 'G').cusps.length, 37);
  });
  test('sidereal Lahiri', () {
    final e = Ephemeris();
    e.setSidMode(SE_SIDM_LAHIRI);
    expect(e.getAyanamsaExUt(jd, SEFLG_SWIEPH), near(23 + 51 / 60 + 11.6009 / 3600));
    expect(e.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SIDEREAL).xx[0], near(256.5156960));
  });
  test('fixed star Aldebaran', () {
    final s = Ephemeris().fixstar2Ut('Aldebaran', jd, SEFLG_SWIEPH);
    expect(s.name, 'Aldebaran,alTau');
    expect(s.calc.xx[0], near(69.7903173));
  });
  test('two contexts do not share settings', () {
    final trop = Ephemeris();
    final sid = Ephemeris()..setSidMode(SE_SIDM_LAHIRI);
    final a = sid.calcUt(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SIDEREAL).xx[0];
    final b = trop.calcUt(jd, SE_SUN, SEFLG_SWIEPH).xx[0];
    expect(a, near(256.5156960));
    expect(b, near(280.3689185));
  });
  test('dispose', () {
    final e = Ephemeris()..dispose();
    e.dispose(); // a second dispose does nothing
    expect(() => e.calcUt(jd, SE_SUN, SEFLG_SWIEPH), throwsStateError);
  });
  test('contexts in parallel isolates', () async {
    // reference values computed in this isolate
    final trop = moonSeries(false);
    final sid = moonSeries(true);
    // 8 isolates (each on its own thread), each with its own context
    final runs = [for (var i = 0; i < 8; i++) Isolate.run(() => moonSeries(i.isEven))];
    final res = await Future.wait(runs);
    for (var i = 0; i < 8; i++) {
      expect(res[i], i.isEven ? sid : trop);
    }
  });
}
