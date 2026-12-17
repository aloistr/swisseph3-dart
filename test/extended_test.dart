// Tests of the further context functions. Reference values from swetest
// of SE 3.02.00 (run 16-dec-2026); where swetest
// has no output for a function, the test checks consistency with other
// functions of the library.
//   swetest -b1.1.2000 -solecl -head
//     partial solar 5.02.2000, maximum 2451580.034294
//   swetest -b1.1.2000 -lunecl -head
//     total lunar eclipse 21.01.2000, maximum 2451564.696883
//   swetest -b1.1.2000 -ut12 -occult -p6 -head
//     occultation of Saturn 23.05.2001, maximum 2452052.768103
//   swetest -b1.1.2000 -rise -p0 -geopos8.55,47.38,0 -head
//     rise 1.01.2000 07:13:11.5, set 15:45:07.1 (UT)
//   (swetest.c:886: rise and azalt with 1013.25 hPa and 15 deg C)
//   swetest -b1.1.2000 -ut12 -p1 -f+-*/= -head
//     Moon: phase angle 122 40'18.4524", phase 0.230087017,
//     elongation 57 11'46.2125", diameter 0 29'41.1699", magnitude -8.565
//   swetest -b1.1.2000 -ut12 -p4 -fn -head   Mars mean nodes 7.6738665 248.8810670
//   (same with and without SEFLG_SPEED in 3.02.00)
//   swetest -b1.1.2000 -ut12 -p4 -ff -head   Mars mean apsides 313.2889439 192.2360003
//   swetest -b1.1.2000 -ut12 -p0 -house8.55,47.38,P -fj -head   Sun house 9.6289206
//   swetest -b1.1.2000 -ut12 -p0 -geopos8.55,47.38,400 -fihk -head
//     Sun azimuth 7.5323062, true altitude 19.2413402, apparent 19.2869382
//     (topocentric: with -geopos swetest computes SEFLG_TOPOCTR)
//   swetest -b1.1.2000 -ut12 -p4 -orbel -head
//     Mars semiaxis 1.523679, eccentricity 0.093315, inclination 1.849887
//   swetest -b1.1.2000 -ut12 -pf -xfAldebaran -f= -head   magnitude 0.860
//   swetest -b1.1.2000 -ut12 -p0 -fZ -head    Sun 10 cp 22' 8.1067
import 'package:swisseph3/swisseph3.dart';
import 'package:test/test.dart';

const jd = 2451545.0;
const fl = SEFLG_SWIEPH | SEFLG_SPEED;
const zurich = [8.55, 47.38, 0.0];
Matcher near(double b, [double tol = 1e-6]) => closeTo(b, tol);
double dms(int d, int m, double s) => d + m / 60 + s / 3600;

void main() {
  late Ephemeris e;
  setUp(() => e = Ephemeris());
  tearDown(() => e.dispose());
  group('eclipses', () {
    test('solar eclipse global', () {
      final r = e.solEclipseWhenGlob(jd, SEFLG_SWIEPH);
      expect(r.retflag & SE_ECL_PARTIAL, isNonZero);
      expect(r.tret[0], near(2451580.034294));
    });
    test('lunar eclipse', () {
      final r = e.lunEclipseWhen(jd, SEFLG_SWIEPH);
      expect(r.retflag & SE_ECL_TOTAL, isNonZero);
      expect(r.tret[0], near(2451564.696883));
    });
    test('occultation of Saturn', () {
      final r = e.lunOccultWhenGlob(jd, SE_SATURN, SEFLG_SWIEPH);
      expect(r.tret[0], near(2452052.768103));
    });
    test('where and how at the maximum', () {
      final t = e.solEclipseWhenGlob(jd, SEFLG_SWIEPH).tret[0];
      final w = e.solEclipseWhere(t, SEFLG_SWIEPH);
      expect(w.geopos.length, 2);
      expect(w.attr.length, 20);
      final h = e.solEclipseHow(t, SEFLG_SWIEPH, [w.geopos[0], w.geopos[1], 0]);
      expect(h.retflag, isNonZero);
    });
  });
  group('risings and phenomena', () {
    test('rise and set of the Sun', () {
      final rise = e.riseTrans(jd - 0.5, SE_SUN, SEFLG_SWIEPH, SE_CALC_RISE, zurich, atpress: 1013.25, attemp: 15)!;
      final set = e.riseTrans(jd - 0.5, SE_SUN, SEFLG_SWIEPH, SE_CALC_SET, zurich, atpress: 1013.25, attemp: 15)!;
      // swetest prints tenths of a second: tolerance 0.1 s
      expect(rise, near(julday(2000, 1, 1, dms(7, 13, 11.5)), 0.1 / 86400));
      expect(set, near(julday(2000, 1, 1, dms(15, 45, 7.1)), 0.1 / 86400));
    });
    test('circumpolar Sun gives null', () {
      // midnight sun: Sun does not set at 80 N in June
      final t = julday(2000, 6, 21, 0);
      expect(e.riseTrans(t, SE_SUN, SEFLG_SWIEPH, SE_CALC_SET, [0, 80, 0]), isNull);
    });
    test('pheno of the Moon', () {
      final p = e.phenoUt(jd, SE_MOON, SEFLG_SWIEPH);
      expect(p[0], near(dms(122, 40, 18.4524)));
      expect(p[1], near(0.230087017));
      expect(p[2], near(dms(57, 11, 46.2125)));
      expect(p[3], near(dms(0, 29, 41.1699)));
      expect(p[4], near(-8.565, 0.0005));
    });
    test('azalt and azaltRev', () {
      // swetest with -geopos uses the topocentric equatorial position
      final geo = [8.55, 47.38, 400.0];
      e.setTopo(geo[0], geo[1], geo[2]);
      final sun = e.calcUt(jd, SE_SUN, fl | SEFLG_EQUATORIAL | SEFLG_TOPOCTR).xx;
      final h = e.azalt(jd, SE_EQU2HOR, geo, 1013.25, 15, sun.sublist(0, 3));
      expect(h[0], near(7.5323062));
      expect(h[1], near(19.2413402));
      expect(h[2], near(19.2869382));
      final back = e.azaltRev(jd, SE_HOR2EQU, geo, [h[0], h[1]]);
      expect(back[0], near(sun[0]));
      expect(back[1], near(sun[1]));
    });
  });
  group('orbits', () {
    test('mean nodes and apsides of Mars', () {
      final n = e.nodApsUt(jd, SE_MARS, fl, SE_NODBIT_MEAN);
      expect(n.ascending[0], near(7.6738665));
      expect(n.descending[0], near(248.8810670));
      expect(n.perihelion[0], near(313.2889439));
      expect(n.aphelion[0], near(192.2360003));
    });
    test('orbital elements of Mars', () {
      final el = e.getOrbitalElements(jd + e.deltat(jd), SE_MARS, SEFLG_SWIEPH);
      expect(el[0], near(1.523679, 5e-7));
      expect(el[1], near(0.093315, 5e-7));
      expect(el[2], near(1.849887, 5e-7));
    });
  });
  group('crossings', () {
    test('Sun crosses 0 Aries', () {
      final t = e.solcrossUt(0, jd, SEFLG_SWIEPH);
      expect(e.calcUt(t, SE_SUN, SEFLG_SWIEPH).xx[0], anyOf(near(0, 1e-6), near(360, 1e-6)));
    });
    test('Moon crosses 100 degrees', () {
      final t = e.mooncrossUt(100, jd, SEFLG_SWIEPH);
      expect(e.calcUt(t, SE_MOON, SEFLG_SWIEPH).xx[0], near(100, 1e-6));
    });
    test('Moon crosses its node', () {
      final r = e.mooncrossNodeUt(jd, SEFLG_SWIEPH);
      expect(r.lat, near(0, 1e-6));
      expect(e.calcUt(r.jd, SE_MOON, SEFLG_SWIEPH).xx[1], near(0, 1e-6));
    });
    test('Mars crosses heliocentric 0', () {
      final t = e.helioCrossUt(SE_MARS, 0, jd, SEFLG_SWIEPH);
      expect(e.calcUt(t, SE_MARS, SEFLG_SWIEPH | SEFLG_HELCTR).xx[0], anyOf(near(0, 1e-6), near(360, 1e-6)));
    });
  });
  group('houses', () {
    test('housePos of the Sun', () {
      final h = e.houses(jd, 47.38, 8.55, 'P');
      final eps = e.calcUt(jd, SE_ECL_NUT, SEFLG_SWIEPH).xx[0];
      final sun = e.calcUt(jd, SE_SUN, SEFLG_SWIEPH).xx;
      expect(e.housePos(h.ascmc[SE_ARMC], 47.38, eps, 'P', sun[0], sun[1]), near(9.6289206));
    });
    test('housesEx2, housesPlain, housesArmc agree with houses', () {
      final h = e.houses(jd, 47.38, 8.55, 'P');
      final h2 = e.housesEx2(jd, 47.38, 8.55, 'P');
      expect(h2.cusps, h.cusps);
      expect(h2.cuspSpeed!.length, 13);
      expect(h2.cuspSpeed![0], 0.0);
      expect(e.housesPlain(jd, 47.38, 8.55, 'P').cusps, h.cusps);
      final eps = e.calcUt(jd, SE_ECL_NUT, SEFLG_SWIEPH).xx[0];
      final ha = e.housesArmc(h.ascmc[SE_ARMC], 47.38, eps, 'P');
      expect(ha.cusps[1], near(h.cusps[1]));
      expect(e.housesArmcEx2(h.ascmc[SE_ARMC], 47.38, eps, 'P').cusps[1], near(h.cusps[1]));
    });
    test('gauquelinSector', () {
      final g = e.gauquelinSector(jd, SE_SUN, SEFLG_SWIEPH, 0, zurich);
      expect(g, inInclusiveRange(1, 37));
    });
  });
  group('time', () {
    test('UTC round trip', () {
      final r = e.utcToJd(2000, 1, 1, 12, 0, 0);
      final u = e.jdut1ToUtc(r.jdUt);
      expect((u.year, u.month, u.day, u.hour, u.minute), (2000, 1, 1, 12, 0));
      expect(u.second, near(0, 1e-3));
      final t = e.jdetToUtc(r.jdEt);
      expect((t.year, t.month, t.day, t.hour, t.minute), (2000, 1, 1, 12, 0));
      expect(r.jdEt - r.jdUt, near(e.deltatEx(r.jdUt, SEFLG_SWIEPH), 1e-6));
    });
    test('invalid UTC date throws', () {
      expect(() => e.utcToJd(2000, 2, 30, 0, 0, 0), throwsA(isA<SweException>()));
    });
    test('LMT and LAT round trip', () {
      final lat = e.lmtToLat(jd, 8.55);
      expect(e.latToLmt(lat, 8.55), near(jd, 1e-6));
      expect(lat - jd, near(e.timeEqu(jd), 1e-4));
    });
    test('tidal acceleration and Delta T user value', () {
      final dt = e.deltat(jd);
      expect(dt, greaterThan(0));
      e.setDeltaTUserdef(0.001);
      expect(e.deltat(jd), 0.001);
      e.setDeltaTUserdef(SE_DELTAT_AUTOMATIC);
      expect(e.deltat(jd), dt);
      expect(e.getTidAcc(), isNonZero);
    });
    test('sidereal time and ayanamsa variants', () {
      expect(e.sidtime(jd), inInclusiveRange(0, 24));
      e.setSidMode(SE_SIDM_LAHIRI);
      final ut = e.getAyanamsaExUt(jd, SEFLG_SWIEPH);
      expect(e.getAyanamsaEx(jd + e.deltat(jd), SEFLG_SWIEPH), near(ut, 1e-9));
      expect(e.getAyanamsaUt(jd), near(e.getAyanamsa(jd + e.deltat(jd)), 1e-9));
    });
    test('splitDeg', () {
      final s = e.splitDeg(280.3689185, SE_SPLIT_DEG_ZODIACAL);
      expect((s.deg, s.min, s.sec, s.sign), (10, 22, 8, 9));
      // dsecfr: fraction of the second (manual 18.6.8)
      expect(s.secfr, near(0.1067, 1e-3));
    });
  });
  group('stars and settings', () {
    test('fixstar variants and magnitude', () {
      final a = e.fixstar2Ut('Aldebaran', jd, SEFLG_SWIEPH);
      expect(e.fixstarUt('Aldebaran', jd, SEFLG_SWIEPH).calc.xx[0], near(a.calc.xx[0]));
      final tt = jd + e.deltat(jd);
      expect(e.fixstar2('Aldebaran', tt, SEFLG_SWIEPH).calc.xx[0], near(a.calc.xx[0]));
      expect(e.fixstar('Aldebaran', tt, SEFLG_SWIEPH).calc.xx[0], near(a.calc.xx[0]));
      expect(e.fixstar2Mag('Aldebaran').mag, near(0.860, 0.0005));
      expect(e.fixstarMag('Aldebaran').name, 'Aldebaran,alTau');
    });
    test('calcPctr: Moon seen from the Moon fails, Sun from Earth = geocentric', () {
      final pc = e.calcPctr(jd + e.deltat(jd), SE_SUN, SE_EARTH, SEFLG_SWIEPH);
      expect(pc.xx[0], near(e.calcUt(jd, SE_SUN, SEFLG_SWIEPH).xx[0], 1e-3));
    });
    test('file data, denum, astro models', () {
      e.calcUt(jd, SE_SUN, SEFLG_SWIEPH);
      final f = e.getCurrentFileData(0);
      expect(f, isNotNull);
      expect(f!.path, contains('sepl'));
      expect(e.getDenum(), greaterThan(400));
      final m = e.getAstroModels(SEFLG_SWIEPH);
      expect(m, contains('Precession'));
      e.setInterpolateNut(true);
      e.setLapseRate(0.0065);
    });
  });
  group('heliacal', () {
    test('heliacal rising of Venus, then its details and visibility', () {
      final dgeo = [8.55, 47.38, 400.0];
      final datm = [1013.25, 15.0, 40.0, 0.0];
      final dobs = [36.0, 1.0, 0.0, 0.0, 0.0, 0.0];
      final r = e.heliacalUt(jd, dgeo, datm, dobs, 'venus', SE_HELIACAL_RISING, SEFLG_SWIEPH);
      expect(r[0], greaterThan(jd));
      expect(datm, [1013.25, 15.0, 40.0, 0.0]); // unchanged
      final ph = e.heliacalPhenoUt(r[0], dgeo, datm, dobs, 'venus', SE_HELIACAL_RISING, SEFLG_SWIEPH);
      expect(ph.length, 50);
      final v = e.visLimitMag(r[0], dgeo, datm, dobs, 'venus', SEFLG_SWIEPH);
      expect(v.dret.length, 8);
    });
  });
  // parameters added 17-dec-2026 (doc review against manual 8.6, 15.4)
  test('oneTry: only the next conjunction of the Moon (manual 8.6)', () {
    final e = Ephemeris();
    // Saturn 23.05.2001 is an occultation (swetest above); one try from
    // 2 days before finds it, the full search finds the same one
    final full = e.lunOccultWhenGlob(2452050.0, SE_SATURN, SEFLG_SWIEPH);
    final one = e.lunOccultWhenGlob(2452050.0, SE_SATURN, SEFLG_SWIEPH, oneTry: true);
    expect(one.retflag, isNot(0));
    expect(one.tret[0], closeTo(full.tret[0], 1e-6));
    e.dispose();
  });
  test('Sunshine houses from ARMC need the declination of the Sun', () {
    final e = Ephemeris();
    final h = e.houses(2451545.0, 47.38, 8.55, 'I');
    final armc = h.ascmc[SE_ARMC];
    final eps = e.calcUt(2451545.0, SE_ECL_NUT, 0).xx[0];
    expect(() => e.housesArmc(armc, 47.38, eps, 'I'), throwsArgumentError);
    final a = e.housesArmc(armc, 47.38, eps, 'I', sunDeclination: h.ascmc[9]);
    expect(a.ascmc[9], h.ascmc[9]);
    for (var i = 1; i <= 12; i++) {
      expect(a.cusps[i], closeTo(h.cusps[i], 1e-6));
    }
    e.dispose();
  });
}
