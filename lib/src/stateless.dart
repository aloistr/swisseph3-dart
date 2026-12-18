// The 28 functions of the C library that use no state (manual swephprg3
// 20.2): plain Dart functions, no Ephemeris needed. Descriptions from the
// manual sections given at each function.
part of 'ephemeris.dart';

// --- library (manual 2.5, 2.6) ---

/// Version of the C library, e.g. "3.02.00" (`swe_version`).
/// {@category Other Functions}
String version() {
  return using((a) {
    final buf = a<Char>(_asMaxch);
    c.swe_version(buf);
    return _text(buf) ?? '';
  });
}

/// Path of the shared library or executable that contains the Swiss
/// Ephemeris (`swe_get_library_path`, manual 2.6).
/// {@category Other Functions}
String getLibraryPath() {
  return using((a) {
    final buf = a<Char>(_asMaxch);
    buf[0] = 0;
    c.swe_get_library_path(buf);
    return _text(buf) ?? '';
  });
}

// --- dates (manual 9.1, 9.2, 18.7.8) ---

/// Julian day number of a calendar date (`swe_julday`, manual 9.1);
/// [hour] is the decimal hour; [gregorian] false for the Julian calendar.
/// No conversion between time scales: for a UTC clock time use
/// [EphemerisTime.utcToJd] (manual 9.2).
/// {@category Calculating a Chart}
double julday(int year, int month, int day, double hour, {bool gregorian = true}) {
  return c.swe_julday(year, month, day, hour, gregorian ? SE_GREG_CAL : SE_JUL_CAL);
}

/// Calendar date and decimal hour of a Julian day number (`swe_revjul`,
/// manual 9.1). No conversion between time scales: for a time in UT1 use
/// [EphemerisTime.jdut1ToUtc].
/// {@category Calculating a Chart}
({int year, int month, int day, double hour}) revjul(double jd, {bool gregorian = true}) {
  return using((a) {
    final y = a<Int>(), m = a<Int>(), d = a<Int>();
    final h = a<Double>();
    c.swe_revjul(jd, gregorian ? SE_GREG_CAL : SE_JUL_CAL, y, m, d, h);
    return (year: y.value, month: m.value, day: d.value, hour: h.value);
  });
}

/// As [julday], but checks whether the date is legal
/// (`swe_date_conversion`, manual 9.1); throws [SweException] if not.
/// {@category Other Functions}
double dateConversion(int year, int month, int day, double hour, {bool gregorian = true}) {
  return using((a) {
    final jd = a<Double>();
    jd.value = 0;
    final ret = c.swe_date_conversion(year, month, day, hour, (gregorian ? 'g' : 'j').codeUnitAt(0), jd);
    if (ret < 0) throw SweException(ret, 'illegal date $year-$month-$day');
    return jd.value;
  });
}

/// Date and time shifted by a time zone (`swe_utc_time_zone`, manual 9.2):
/// local civil time to UTC with the offset [timezone] in hours (east of
/// Greenwich positive, e.g. 1 for CET); for UTC to local time give
/// -timezone. The library has no time zone data.
/// {@category Other Functions}
UtcDate utcTimeZone(int year, int month, int day, int hour, int minute, double second, double timezone) {
  return using((a) {
    final y = a<Int32>(), mo = a<Int32>(), d = a<Int32>(), h = a<Int32>(), mi = a<Int32>();
    final s = a<Double>();
    c.swe_utc_time_zone(year, month, day, hour, minute, second, timezone, y, mo, d, h, mi, s);
    return (year: y.value, month: mo.value, day: d.value, hour: h.value, minute: mi.value, second: s.value);
  });
}

/// Day of week, 0 = Monday ... 6 = Sunday (`swe_day_of_week`).
/// {@category Other Functions}
int dayOfWeek(double jd) => c.swe_day_of_week(jd);

// --- angles (manual 18.6.4 - 18.6.7, 18.7.3, 18.7.5) ---

/// Angle normalized to 0 <= x < 360 degrees (`swe_degnorm`).
/// {@category Other Functions}
double degnorm(double x) => c.swe_degnorm(x);

/// Angle normalized to 0 <= x < 2 PI (`swe_radnorm`).
/// {@category Other Functions}
double radnorm(double x) => c.swe_radnorm(x);

/// Midpoint of the shorter arc between [x0] and [x1] in degrees, 0 .. 360;
/// for opposite points x0 - 90 (`swe_deg_midp`).
/// {@category Other Functions}
double degMidp(double x1, double x0) => c.swe_deg_midp(x1, x0);

/// As [degMidp] in radians, 0 .. 2 PI (`swe_rad_midp`).
/// {@category Other Functions}
double radMidp(double x1, double x0) => c.swe_rad_midp(x1, x0);

/// Distance [p1] - [p2] in degrees, normalized to 0 .. 360 (`swe_difdegn`).
/// {@category Other Functions}
double difdegn(double p1, double p2) => c.swe_difdegn(p1, p2);

/// Distance [p1] - [p2] in degrees, normalized to -180 .. 180 (`swe_difdeg2n`).
/// {@category Other Functions}
double difdeg2n(double p1, double p2) => c.swe_difdeg2n(p1, p2);

/// Distance [p1] - [p2] in radians, normalized to -PI .. PI (`swe_difrad2n`).
/// {@category Other Functions}
double difrad2n(double p1, double p2) => c.swe_difrad2n(p1, p2);

// --- centiseconds, 1/100 arc second, 32-bit (manual 18.7) ---

/// Centiseconds (1/100 arcsec, 360 degrees = 129600000) normalized to
/// 0 .. 360 degrees (`swe_csnorm`, manual 18.7.1).
/// {@category Other Functions}
int csnorm(int p) => c.swe_csnorm(p);

/// Distance [p1] - [p2] in centiseconds, normalized to 0 .. 360 degrees
/// (`swe_difcsn`).
/// {@category Other Functions}
int difcsn(int p1, int p2) => c.swe_difcsn(p1, p2);

/// Distance [p1] - [p2] in centiseconds, normalized to -180 .. 180 degrees
/// (`swe_difcs2n`).
/// {@category Other Functions}
int difcs2n(int p1, int p2) => c.swe_difcs2n(p1, p2);

/// Centiseconds rounded to seconds, but at 29.5959 always down
/// (`swe_csroundsec`).
/// {@category Other Functions}
int csroundsec(int x) => c.swe_csroundsec(x);

/// Double to 32-bit integer with rounding, no overflow check (`swe_d2l`).
/// {@category Other Functions}
int d2l(double x) => c.swe_d2l(x);

// one-character C argument, e.g. a separator
int _char(String s, String what) {
  if (s.length != 1 || s.codeUnitAt(0) > 127) throw ArgumentError('$what must be one ASCII character: "$s"');
  return s.codeUnitAt(0);
}

/// Time string "hh:mm:ss" of centiseconds, [separator] between the parts;
/// [suppressZero] leaves out zero seconds (`swe_cs2timestr`).
/// {@category Other Functions}
String cs2timestr(int t, {String separator = ':', bool suppressZero = false}) {
  final sep = _char(separator, 'separator');
  return using((a) {
    final buf = a<Char>(_asMaxch);
    buf[0] = 0;
    c.swe_cs2timestr(t, sep, suppressZero ? 1 : 0, buf);
    return _text(buf) ?? '';
  });
}

/// Longitude or latitude string, e.g. "8E33" ([plus] for positive values,
/// [minus] for negative ones) of centiseconds (`swe_cs2lonlatstr`).
/// {@category Other Functions}
String cs2lonlatstr(int t, String plus, String minus) {
  final p = _char(plus, 'plus'), m = _char(minus, 'minus');
  return using((a) {
    final buf = a<Char>(_asMaxch);
    buf[0] = 0;
    c.swe_cs2lonlatstr(t, p, m, buf);
    return _text(buf) ?? '';
  });
}

/// Degrees string within the sign (0 .. 30 degrees) of centiseconds
/// (`swe_cs2degstr`).
/// {@category Other Functions}
String cs2degstr(int t) {
  return using((a) {
    final buf = a<Char>(_asMaxch);
    buf[0] = 0;
    c.swe_cs2degstr(t, buf);
    return _text(buf) ?? '';
  });
}

// --- coordinates and refraction (manual 8.16, 18.6.1, 18.6.2) ---

/// Ecliptic <-> equatorial transformation of longitude, latitude and
/// distance [x] (3 doubles) (`swe_cotrans`, manual 18.6.1): [eps] is the
/// obliquity in degrees, positive for equator -> ecliptic, negative for
/// ecliptic -> equator.
/// {@category Other Functions}
List<double> cotrans(List<double> x, double eps) {
  return using((a) {
    final xo = _dbl(a, x), xn = _dbl(a);
    c.swe_cotrans(xo, xn, eps);
    return _list(xn, 3);
  });
}

/// As [cotrans] for position and speed, 6 doubles (`swe_cotrans_sp`).
/// {@category Other Functions}
List<double> cotransSp(List<double> x, double eps) {
  return using((a) {
    final xo = _dbl(a, x), xn = _dbl(a);
    c.swe_cotrans_sp(xo, xn, eps);
    return _list(xn, 6);
  });
}

/// True altitude to apparent altitude or back (`swe_refrac`, manual 8.16);
/// [calcFlag] SE_TRUE_TO_APP or SE_APP_TO_TRUE.
/// {@category Other Functions}
double refrac(double inalt, double atpress, double attemp, int calcFlag) =>
    c.swe_refrac(inalt, atpress, attemp, calcFlag);

/// As [refrac] with the observer's altitude [geoalt] in m and the
/// [lapseRate] in K/m (`swe_refrac_extended`, manual 8.16); returns the
/// result and the 4 doubles of dret.
/// {@category Other Functions}
({double altitude, List<double> dret}) refracExtended(
    double inalt, double geoalt, double atpress, double attemp, double lapseRate, int calcFlag) {
  return using((a) {
    final dret = _dbl(a);
    final r = c.swe_refrac_extended(inalt, geoalt, atpress, attemp, lapseRate, calcFlag, dret);
    return (altitude: r, dret: _list(dret, 4));
  });
}

// --- names (manual 12.1, 15.1) ---

/// Name of a sidereal mode, e.g. SE_SIDM_LAHIRI -> "Lahiri"
/// (`swe_get_ayanamsa_name`); null for an unknown mode.
/// {@category Other Functions}
String? getAyanamsaName(int sidMode) => _text(c.swe_get_ayanamsa_name(sidMode));

/// Name of a house system, e.g. 'P' -> "Placidus" (`swe_house_name`).
/// {@category Calculating a Chart}
String houseName(String hsys) => _text(c.swe_house_name(hsys.codeUnitAt(0))) ?? '';
