// Delta T, tidal acceleration, UTC, time equation, sidereal time,
// ayanamsa and split_deg (manual swephprg3 chapters 9, 10, 12, 17, 18.6).
part of 'ephemeris.dart';

/// A date and time (UTC or local civil time) as returned by
/// [EphemerisTime.jdetToUtc], [EphemerisTime.jdut1ToUtc] and
/// [utcTimeZone]. `second` is decimal; at a past leap second it may be
/// up to 60.9999 (manual 9.2).
/// {@category Other Functions}
typedef UtcDate = ({int year, int month, int day, int hour, int minute, double second});

/// Time functions of [Ephemeris] (manual 9, 10, 12, 17, 18.6.8).
///
/// Time scales (manual 9.2): planets and fixed stars need Terrestrial
/// Time (TT, "jdEt"); houses, sidereal time and the functions with "Ut"
/// in their names need UT1 ("jdUt"). [julday] of a clock time gives
/// neither; convert a UTC date with [utcToJd], and back with [jdut1ToUtc]
/// or [jdetToUtc]. UT1 = TT - Delta T.
/// {@category Other Functions}
extension EphemerisTime on Ephemeris {
  // --- Delta T ---

  /// Delta T = TT - UT1 in days for a Julian day in UT (`swe_ctx_deltat`,
  /// manual 10.2), the older function: consistent only if the program
  /// always uses the same ephemeris flag and files; [deltatEx] is better.
  double deltat(double jdUt) => c.swe_ctx_deltat(_p, jdUt);

  /// Delta T = TT - UT1 in days for a Julian day in UT
  /// (`swe_ctx_deltat_ex`, manual 10.1). [flags]: the ephemeris flag
  /// (SEFLG_SWIEPH or SEFLG_JPLEPH) whose tidal acceleration is used. A
  /// warning of the library is dropped.
  double deltatEx(double jdUt, int flags) {
    return using((a) => c.swe_ctx_deltat_ex(_p, jdUt, flags, _serr(a)));
  }

  /// Tidal acceleration of the Moon used for Delta T, e.g. -25.936
  /// (`swe_ctx_get_tid_acc`, manual 10.3); set automatically from the
  /// ephemeris files used, unless set with [setTidAcc].
  double getTidAcc() => c.swe_ctx_get_tid_acc(_p);

  /// Sets the tidal acceleration (`swe_ctx_set_tid_acc`, manual 10.3), e.g.
  /// SE_TIDAL_DE200; this blocks the automatic setting until it is called
  /// with SE_TIDAL_AUTOMATIC. Usually not needed.
  void setTidAcc(double tAcc) => c.swe_ctx_set_tid_acc(_p, tAcc);

  /// Sets a fixed Delta T in days (`swe_ctx_set_delta_t_userdef`, manual
  /// 10.4), used by [deltat], [deltatEx] and all functions with a time in
  /// UT; SE_DELTAT_AUTOMATIC switches back to the computed Delta T.
  void setDeltaTUserdef(double dt) => c.swe_ctx_set_delta_t_userdef(_p, dt);

  // --- UTC ---

  /// Julian days of a UTC date and time (`swe_ctx_utc_to_jd`, manual 9.2):
  /// `jdEt` in TT for the planets, `jdUt` in UT1 for the houses and the
  /// functions with "Ut" in their names. Before 1972 the input is taken as
  /// UT1. For a local clock time, convert it to UTC first with
  /// [utcTimeZone]. Throws [SweException] for an invalid date.
  ({double jdEt, double jdUt}) utcToJd(int year, int month, int day, int hour, int minute, double second,
      {bool gregorian = true}) {
    return using((a) {
      final dret = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_utc_to_jd(_p, year, month, day, hour, minute, second, gregorian ? SE_GREG_CAL : SE_JUL_CAL, dret, serr);
      _check(ret, serr);
      return (jdEt: dret[0], jdUt: dret[1]);
    });
  }

  // common part of jdetToUtc and jdut1ToUtc
  UtcDate _toUtc(double jd, bool gregorian, bool et) {
    return using((a) {
      final y = a<Int32>(), mo = a<Int32>(), d = a<Int32>(), h = a<Int32>(), mi = a<Int32>();
      final s = a<Double>();
      final g = gregorian ? SE_GREG_CAL : SE_JUL_CAL;
      if (et) {
        c.swe_ctx_jdet_to_utc(_p, jd, g, y, mo, d, h, mi, s);
      } else {
        c.swe_ctx_jdut1_to_utc(_p, jd, g, y, mo, d, h, mi, s);
      }
      return (year: y.value, month: mo.value, day: d.value, hour: h.value, minute: mi.value, second: s.value);
    });
  }

  /// UTC date and time of a Julian day in TT (`swe_ctx_jdet_to_utc`,
  /// manual 9.2).
  UtcDate jdetToUtc(double jdEt, {bool gregorian = true}) => _toUtc(jdEt, gregorian, true);

  /// UTC date and time of a Julian day in UT1 (`swe_ctx_jdut1_to_utc`,
  /// manual 9.2), e.g. of a rising or eclipse time; not [revjul], which
  /// does not convert UT1 to UTC.
  UtcDate jdut1ToUtc(double jdUt, {bool gregorian = true}) => _toUtc(jdUt, gregorian, false);

  // --- local time ---

  /// Equation of time E = LAT - LMT (local apparent minus local mean
  /// time) in days, for a Julian day in UT (`swe_ctx_time_equ`, manual
  /// 9.4); up to about 20 minutes.
  double timeEqu(double jdUt) {
    return using((a) {
      final te = a<Double>();
      te.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_time_equ(_p, jdUt, te, serr), serr);
      return te.value;
    });
  }

  /// Local apparent time (true solar time, Julian day) from local mean time
  /// [jdLmt] at the geographic longitude [geolon] (east positive)
  /// (`swe_ctx_lmt_to_lat`, manual 9.4).
  double lmtToLat(double jdLmt, double geolon) {
    return using((a) {
      final r = a<Double>();
      r.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_lmt_to_lat(_p, jdLmt, geolon, r, serr), serr);
      return r.value;
    });
  }

  /// Local mean time (Julian day) from local apparent time [jdLat], e.g.
  /// of a historical date noted in true solar time (`swe_ctx_lat_to_lmt`,
  /// manual 9.4).
  double latToLmt(double jdLat, double geolon) {
    return using((a) {
      final r = a<Double>();
      r.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_lat_to_lmt(_p, jdLat, geolon, r, serr), serr);
      return r.value;
    });
  }

  // --- sidereal time ---

  /// Sidereal time at Greenwich in hours for a Julian day in UT
  /// (`swe_ctx_sidtime`, manual 17). Times 15 it is the ARMC at Greenwich
  /// in degrees.
  double sidtime(double jdUt) => c.swe_ctx_sidtime(_p, jdUt);

  /// As [sidtime] with the obliquity of the ecliptic [eps] and the
  /// nutation in longitude [nut] given in degrees (`swe_ctx_sidtime0`,
  /// manual 17).
  double sidtime0(double jdUt, double eps, double nut) => c.swe_ctx_sidtime0(_p, jdUt, eps, nut);

  // --- ayanamsa ---

  /// Ayanamsa (tropical minus sidereal position) in degrees of the mode
  /// set with [Ephemeris.setSidMode], for a Julian day in UT
  /// (`swe_ctx_get_ayanamsa_ex_ut`, manual 12.2). Includes nutation,
  /// unless [flags] contains SEFLG_NONUT; [flags] also has the ephemeris
  /// flag. For sidereal positions use [Ephemeris.calcUt] with
  /// SEFLG_SIDEREAL, not tropical positions minus the ayanamsa.
  double getAyanamsaExUt(double jdUt, int flags) {
    return using((a) {
      final daya = a<Double>();
      daya.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_get_ayanamsa_ex_ut(_p, jdUt, flags, daya, serr), serr);
      return daya.value;
    });
  }

  /// As [getAyanamsaExUt] for a Julian day in TT
  /// (`swe_ctx_get_ayanamsa_ex`).
  double getAyanamsaEx(double jdEt, int flags) {
    return using((a) {
      final daya = a<Double>();
      daya.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_get_ayanamsa_ex(_p, jdEt, flags, daya, serr), serr);
      return daya.value;
    });
  }

  /// Ayanamsa in degrees without nutation, Julian day in UT
  /// (`swe_ctx_get_ayanamsa_ut`; older function, manual 12.2).
  double getAyanamsaUt(double jdUt) => c.swe_ctx_get_ayanamsa_ut(_p, jdUt);

  /// Ayanamsa in degrees without nutation, Julian day in TT
  /// (`swe_ctx_get_ayanamsa`; older function).
  double getAyanamsa(double jdEt) => c.swe_ctx_get_ayanamsa(_p, jdEt);

  // --- degrees ---

  /// Splits decimal degrees [ddeg] into degrees, minutes, seconds,
  /// fraction of a second (`secfr`, 0 <= secfr < 1) and sign
  /// (`swe_ctx_split_deg`, manual 18.6.8). [roundflag] 0 (no rounding) or
  /// a combination of SE_SPLIT_DEG_ROUND_SEC, SE_SPLIT_DEG_ROUND_MIN,
  /// SE_SPLIT_DEG_ROUND_DEG, SE_SPLIT_DEG_ZODIACAL (degrees within the
  /// zodiac sign, `sign` the sign number 0 - 11), SE_SPLIT_DEG_NAKSHATRA
  /// (within the nakshatra, `sign` its number 0 - 26), SE_SPLIT_DEG_KEEP_SIGN
  /// (do not round up into the next sign or nakshatra),
  /// SE_SPLIT_DEG_KEEP_DEG (do not round up into the next degree).
  /// Without ZODIACAL or NAKSHATRA, `sign` is the +1 or -1 sign of
  /// [ddeg].
  ({int deg, int min, int sec, double secfr, int sign}) splitDeg(double ddeg, int roundflag) {
    return using((a) {
      final d = a<Int32>(), m = a<Int32>(), s = a<Int32>(), sg = a<Int32>();
      final fr = a<Double>();
      c.swe_ctx_split_deg(_p, ddeg, roundflag, d, m, s, fr, sg);
      return (deg: d.value, min: m.value, sec: s.value, secfr: fr.value, sign: sg.value);
    });
  }
}
