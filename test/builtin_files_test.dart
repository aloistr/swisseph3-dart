// Built-in sefstars.txt and seorbel.txt of SE 3.02 (swefile.c
// 741-765). An empty temporary directory as ephePath makes sure
// that nothing comes from a default ephemeris directory. Condition: a file
// in the ephemeris path overrides the built-in data, so that users can add
// their own stars and fictitious bodies.
// Reference: swetest -b1.1.2000 -ut12 -pf -xfAldebaran -fPl -head
//   (SE 3.02.00) Aldebaran,alTau 69.7903173
// seorbel.txt entry 21 is Planet_9: body SE_FICT_OFFSET_1 + 21 = 60; the
// first SE_NFICT_ELEM = 15 bodies also have elements in swemplan.c.
import 'dart:io';
import 'package:swisseph3/swisseph3.dart';
import 'package:test/test.dart';

const jd = 2451545.0;
const planet9 = SE_FICT_OFFSET_1 + 21;

void main() {
  late Directory empty;
  setUp(() => empty = Directory.systemTemp.createTempSync('swisseph3_test'));
  tearDown(() => empty.deleteSync(recursive: true));
  test('fixed star and Planet_9 without any file', () {
    final e = Ephemeris(ephePath: empty.path);
    final s = e.fixstar2Ut('Aldebaran', jd, SEFLG_SWIEPH);
    expect(s.name, 'Aldebaran,alTau');
    expect(s.calc.xx[0], closeTo(69.7903173, 1e-6));
    expect(e.getPlanetName(planet9), 'Planet_9');
    expect(e.calcUt(jd, planet9, SEFLG_SWIEPH).xx[0], inInclusiveRange(0, 360));
    e.dispose();
  });
  test('files in the ephemeris path override the built-in data', () {
    final sep = Platform.pathSeparator;
    final orb = File('test/data/seorbel.txt').readAsStringSync();
    expect(orb, contains('Planet_9'));
    File('${empty.path}${sep}seorbel.txt').writeAsStringSync(orb.replaceFirst('Planet_9', 'MyPlanet9'));
    final stars = File('test/data/sefstars.txt').readAsStringSync();
    // names are padded with blanks in the file, e.g. "Aldebaran  ,alTau"
    final aldebaran = RegExp(r'^Aldebaran *,alTau', multiLine: true);
    expect(stars, contains(aldebaran));
    File('${empty.path}${sep}sefstars.txt').writeAsStringSync(stars.replaceFirst(aldebaran, 'MyAldebaran,alTau'));
    final e = Ephemeris(ephePath: empty.path);
    expect(e.getPlanetName(planet9), 'MyPlanet9');
    final s = e.fixstar2Ut('MyAldebaran', jd, SEFLG_SWIEPH);
    expect(s.name, 'MyAldebaran,alTau');
    expect(s.calc.xx[0], closeTo(69.7903173, 1e-6));
    e.dispose();
  });
  test('a path too long for the C library throws', () {
    final e = Ephemeris();
    expect(() => e.setEphePath('/x' * 122), throwsA(isA<SweException>()));
    e.dispose();
  });
}
