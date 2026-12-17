// Tests of the 28 functions without state (manual swephprg3 20.2). The
// expected values follow from the manual (sections at each test) and the
// C code of SE 3.02.00 named there; no swetest output exists for them.
import 'dart:math';
import 'package:swisseph3/swisseph3.dart';
import 'package:test/test.dart';

Matcher near(double b, [double tol = 1e-9]) => closeTo(b, tol);
// centiseconds of degrees, minutes, seconds (manual 18.7: 1/100 arc second)
int cs(int d, int m, int s) => ((d * 60 + m) * 60 + s) * 100;
const deg = '°'; // degree sign, UTF-8 in the C library (sweodef.h:139)

void main() {
  test('library', () {
    expect(version(), '3.02.00');
    expect(getLibraryPath(), isNotEmpty);
  });
  test('dates (manual 9.1, 9.2)', () {
    expect(dateConversion(2000, 1, 1, 12.0), julday(2000, 1, 1, 12.0));
    expect(dateConversion(1000, 1, 1, 0, gregorian: false), julday(1000, 1, 1, 0, gregorian: false));
    expect(() => dateConversion(2000, 2, 30, 0), throwsA(isA<SweException>()));
    // manual 9.2: local civil time to UTC with +d_timezone, back with -d_timezone
    final u = utcTimeZone(2000, 1, 1, 0, 30, 0, 2.0);
    expect((u.year, u.month, u.day, u.hour, u.minute), (1999, 12, 31, 22, 30));
    final l = utcTimeZone(u.year, u.month, u.day, u.hour, u.minute, u.second, -2.0);
    expect((l.year, l.month, l.day, l.hour, l.minute), (2000, 1, 1, 0, 30));
  });
  test('angles (manual 18.6.4 - 18.6.7, 18.7.3, 18.7.5)', () {
    expect(radnorm(-1), near(2 * pi - 1));
    expect(degMidp(10, 350), anyOf(near(0), near(360)));
    expect(degMidp(180, 0), near(270)); // opposite points: x0 - 90, normalized
    expect(radMidp(pi / 2, 0), near(pi / 4));
    expect(difdegn(10, 350), near(20));
    expect(difdeg2n(10, 350), near(20));
    expect(difdeg2n(350, 10), near(-20));
    expect(difrad2n(0, 3 * pi / 2), near(pi / 2));
  });
  test('centiseconds (manual 18.7.1 - 18.7.7)', () {
    const full = 360 * 360000;
    expect(csnorm(-100), full - 100);
    expect(difcsn(100, 200), full - 100);
    expect(difcs2n(100, 200), -100);
    expect(csroundsec(cs(12, 34, 56) + 50), cs(12, 34, 57));
    // last second of a sign is rounded down (swephlib.c swe_csroundsec)
    expect(csroundsec(cs(29, 59, 59) + 99), cs(29, 59, 59));
    expect(d2l(2.5), 3);
    expect(d2l(-2.5), -3);
    expect(d2l(2.49), 2);
  });
  test('strings (manual 18.7.9 - 18.7.11, formats of swephlib.c)', () {
    expect(cs2timestr(cs(12, 34, 56)), '12:34:56');
    expect(cs2timestr(cs(12, 34, 0), suppressZero: true), '12:34');
    expect(cs2timestr(cs(8, 5, 9), separator: '.'), '08.05.09');
    expect(cs2lonlatstr(cs(8, 33, 0), 'E', 'W'), '8E33');
    expect(cs2lonlatstr(-cs(47, 22, 48), 'N', 'S'), "47S22'48");
    expect(cs2degstr(cs(12, 34, 56)), "12${deg}34'56");
    expect(cs2degstr(cs(29, 59, 59) + 50), "29${deg}59'59");
    expect(() => cs2timestr(0, separator: '::'), throwsArgumentError);
  });
  test('cotrans (manual 18.6.1, 18.6.2)', () {
    const eps = 23.4;
    // ecliptic -> equator: eps negative; at longitude 90 the declination is eps
    final equ = cotrans([90, 0, 1], -eps);
    expect(equ[0], near(90, 1e-9));
    expect(equ[1], near(eps, 1e-9));
    final back = cotrans(equ, eps);
    expect(back[0], near(90, 1e-9));
    expect(back[1], near(0, 1e-9));
    final sp = cotransSp([90, 0, 1, 1, 0, 0], -eps);
    expect(sp.length, 6);
    expect(cotransSp(sp, eps)[3], near(1, 1e-9));
  });
  test('refraction (manual 8.16)', () {
    final app = refrac(1.0, 1013.25, 15, SE_TRUE_TO_APP);
    expect(app, greaterThan(1.0));
    expect(app, lessThan(2.0));
    final ext = refracExtended(1.0, 0, 1013.25, 15, 0.0065, SE_TRUE_TO_APP);
    expect(ext.dret.length, 4);
    expect(ext.altitude, greaterThan(1.0));
  });
  test('names (manual 12.1, 15.1; swesid.c swe_get_ayanamsa_name)', () {
    expect(getAyanamsaName(SE_SIDM_LAHIRI), 'Lahiri');
    expect(getAyanamsaName(-5), isNull);
    expect(houseName('K'), 'Koch');
  });
}
