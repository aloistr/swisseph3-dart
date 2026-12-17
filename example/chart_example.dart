// Minimal natal chart calculation with swisseph3 (Dart binding of Swiss
// Ephemeris 3). Dart version of chart_example.py of pyswisseph3 and
// chart_example.js of the Node.js package swisseph3; the output is the
// same. It uses the constant names of the C library (SE_SUN, SEFLG_SPEED,
// ...). The house cusps are indexed as in the C library: cusps[1] is
// house 1, cusps[0] is unused (0).
//
//   dart run example/chart_example.dart [date [time [lat [lon [place]]]]]
//
//   date  YYYY-MM-DD (Gregorian calendar)
//   time  HH:MM or HH:MM:SS in UTC (no time zones)
//   lat   geographic latitude, degrees and minutes: 47n20 (s for south)
//   lon   geographic longitude, degrees and minutes: 8e35 (w for west)
//         (decimal degrees also work, north and east positive: 47.3333)
//   place name of the place, only for the output; in quotes if it has
//         spaces (default: Zollikon, Switzerland with the default
//         coordinates, else none)
//
// Missing arguments are taken from the built-in example, the Swiss
// Ephemeris birth chart: 30 Sept 1997, 16:00 local time = 14:00 UTC,
// Zollikon, Switzerland (47n20, 8e35),
// https://www.astro.com/swisseph/swephchart_e.htm
//   dart run example/chart_example.dart 1997-09-30 14:00 47n20 8e35 "Zollikon, Switzerland"
//
// When an astronomical telescope is built, the moment of 'first light' is
// celebrated. For the Swiss Ephemeris, we use the 'first laser light', the
// burning of the first CDROM for a licensed customer, as the appropriate
// moment of birth.
//
// Swiss Ephemeris 3 has the planets of 1200-2400 compiled into the
// library; for this period no ephemeris files are needed. The program
// reports whether the compiled-in data or a file in EPHE_PATH was used.
//
// For simplicity, the time is converted with julday() as in the other two
// examples; for exact charts convert a clock time with utcTimeZone() and
// Ephemeris.utcToJd() (manual 9.2).
import 'dart:io';
import 'package:swisseph3/swisseph3.dart';

// directory with sepl_*.se3 etc.; adjust, or set EPHE_PATH
final ephePath = Platform.environment['EPHE_PATH'] ?? '/usr/share/sweph/ephe';
const signs = ['Ari', 'Tau', 'Gem', 'Cnc', 'Leo', 'Vir', 'Lib', 'Sco', 'Sgr', 'Cap', 'Aqr', 'Psc'];
const planets = [
  SE_SUN, SE_MOON, SE_MERCURY, SE_VENUS, SE_MARS, SE_JUPITER, //
  SE_SATURN, SE_URANUS, SE_NEPTUNE, SE_PLUTO, SE_MEAN_NODE, SE_CHIRON,
];
// aspect name, angle, orb
const aspects = [('Conjunction', 0, 8), ('Opposition', 180, 8), ('Trine', 120, 7), ('Square', 90, 7), ('Sextile', 60, 5)];
const defaults = ['1997-09-30', '14:00', '47n20', '8e35'];

// right-aligned number with leading spaces or zeros
String pad(Object n, int width, [String ch = ' ']) => '$n'.padLeft(width, ch);

// ecliptic longitude -> '15°23'07" Ari'
String fmtLon(double lon) {
  final sign = lon ~/ 30;
  final d = lon % 30;
  var deg = d.floor();
  final m = (d - deg) * 60;
  var mi = m.floor();
  var sec = ((m - mi) * 60).round();
  if (sec == 60) {
    sec = 0;
    mi += 1;
  }
  if (mi == 60) {
    mi = 0;
    deg += 1;
  }
  return '${pad(deg, 2)}°${pad(mi, 2, '0')}\'${pad(sec, 2, '0')}" ${signs[sign]}';
}

// '47n20' or '8e35' (degrees, letter, minutes) or decimal -> degrees;
// pos/neg are the letters of the positive and negative direction
double parseCoord(String s, String pos, String neg) {
  s = s.toLowerCase();
  for (final (letter, sign) in [(pos, 1), (neg, -1)]) {
    if (s.contains(letter)) {
      final parts = s.split(letter);
      if (parts.length != 2 || !RegExp(r'^\d+$').hasMatch(parts[0]) || !RegExp(r'^\d*$').hasMatch(parts[1])) {
        throw const FormatException('bad coordinate');
      }
      return sign * (int.parse(parts[0]) + (parts[1].isEmpty ? 0 : int.parse(parts[1])) / 60);
    }
  }
  final x = double.tryParse(s);
  if (x == null) throw const FormatException('bad coordinate');
  return x;
}

// degrees -> '47n20' / '8e35' (rounded to the minute)
String fmtCoord(double x, String pos, String neg) {
  final m = (x.abs() * 60).round();
  return '${m ~/ 60}${x >= 0 ? pos : neg}${pad(m % 60, 2, '0')}';
}

// date and time in UTC -> Julian day (UT)
double julianDayUt(int year, int month, int day, int hour, int minute, [int second = 0]) {
  final h = hour + minute / 60 + second / 3600;
  return julday(year, month, day, h);
}

typedef Position = ({double lon, double lat, double speed});

Map<String, Position> planetPositions(Ephemeris e, double jdUt) {
  const flags = SEFLG_SWIEPH | SEFLG_SPEED;
  final result = <String, Position>{};
  for (final p in planets) {
    try {
      final r = e.calcUt(jdUt, p, flags);
      result[e.getPlanetName(p)] = (lon: r.xx[0], lat: r.xx[1], speed: r.xx[3]);
    } on SweException catch (x) {
      // e.g. outside 1200-2400 without sepl_*.se3
      print('  skipped ${e.getPlanetName(p)}: ${x.message}');
    }
  }
  return result;
}

List<(String, String, String, double)> findAspects(Map<String, Position> pos) {
  final names = pos.keys.toList();
  final found = <(String, String, String, double)>[];
  for (var i = 0; i < names.length; i++) {
    for (var j = i + 1; j < names.length; j++) {
      final a = names[i], b = names[j];
      var diff = (pos[a]!.lon - pos[b]!.lon).abs() % 360;
      if (diff > 180) diff = 360 - diff;
      for (final (asp, angle, orb) in aspects) {
        if ((diff - angle).abs() <= orb) found.add((a, asp, b, diff - angle));
      }
    }
  }
  return found;
}

Never usage([String? msg]) {
  if (msg != null) stderr.writeln('error: $msg');
  stderr.writeln('usage: dart run example/chart_example.dart [date [time [lat [lon [place]]]]]');
  stderr.writeln('  date YYYY-MM-DD, time HH:MM[:SS] UTC, lat 47n20, lon 8e35, place name');
  exit(msg == null ? 0 : 2);
}

void main(List<String> argv) {
  if (argv.contains('-h') || argv.contains('--help')) usage();
  if (argv.length > 5) usage('too many arguments');
  final args = [for (var i = 0; i < 4; i++) i < argv.length ? argv[i] : defaults[i]];
  final dm = RegExp(r'^(\d+)-(\d+)-(\d+)$').firstMatch(args[0]);
  final tm = RegExp(r'^(\d+):(\d+)(?::(\d+))?$').firstMatch(args[1]);
  if (dm == null || tm == null) usage('date must be YYYY-MM-DD and time HH:MM or HH:MM:SS');
  final double lat, lon;
  try {
    lat = parseCoord(args[2], 'n', 's');
    lon = parseCoord(args[3], 'e', 'w');
  } on FormatException {
    usage('latitude like 47n20, longitude like 8e35');
  }
  final isDefault = [for (var i = 0; i < 4; i++) args[i] == defaults[i]].every((x) => x);
  final place = argv.length > 4 ? argv[4] : (args[2] == '47n20' && args[3] == '8e35' ? 'Zollikon, Switzerland' : '');
  final year = int.parse(dm[1]!), month = int.parse(dm[2]!), day = int.parse(dm[3]!);
  final hour = int.parse(tm[1]!), minute = int.parse(tm[2]!), second = tm[3] == null ? 0 : int.parse(tm[3]!);
  if (isDefault) print('Swiss Ephemeris birth chart');
  final e = Ephemeris(ephePath: ephePath);
  final jd = julianDayUt(year, month, day, hour, minute, second);
  print('Birth: ${pad(year, 4, '0')}-${pad(month, 2, '0')}-${pad(day, 2, '0')}'
      ' ${pad(hour, 2, '0')}:${pad(minute, 2, '0')}:${pad(second, 2, '0')} UTC'
      '  JD(UT) = ${jd.toStringAsFixed(6)}');
  final coord = '${fmtCoord(lat, 'n', 's')} ${fmtCoord(lon, 'e', 'w')}';
  print(place.isNotEmpty ? 'Place: $place, $coord\n' : 'Place: $coord\n');
  final pos = planetPositions(e, jd);
  print('Planets:');
  for (final MapEntry(key: name, value: d) in pos.entries) {
    final retro = d.speed < 0 ? ' R' : '';
    print('  ${name.padRight(12)} ${fmtLon(d.lon)}$retro');
  }
  // SE3 has the planets of 1200-2400 compiled into the library. The file
  // name of the last calculation has no directory if the compiled-in data
  // were used, and the full path if a file was read.
  String eph;
  try {
    e.calcUt(jd, SE_SUN, SEFLG_SWIEPH);
    final file = e.getCurrentFileData(0)?.path ?? '';
    final hasDir = file.contains('/') || file.contains(r'\');
    eph = hasDir ? 'file $file' : 'compiled into the library ($file)';
  } on SweException catch (x) {
    eph = 'none (${x.message})';
  }
  print('\n  ephemeris used: $eph');
  final h = e.houses(jd, lat, lon, 'P');
  print('\nHouses (Placidus):');
  print('  ASC  ${fmtLon(h.ascmc[SE_ASC])}');
  print('  MC   ${fmtLon(h.ascmc[SE_MC])}');
  for (var i = 1; i <= 12; i++) {
    print('  ${pad(i, 2)}   ${fmtLon(h.cusps[i])}');
  }
  print('\nAspects:');
  for (final (p1, asp, p2, orb) in findAspects(pos)) {
    final o = (orb >= 0 ? '+' : '') + orb.toStringAsFixed(2);
    print('  ${p1.padRight(12)} ${asp.padRight(12)} ${p2.padRight(12)} orb $o°');
  }
  e.dispose();
}
