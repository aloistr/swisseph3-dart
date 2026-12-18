// Eclipses, occultations, planetary phenomena, horizon coordinates,
// risings, settings and meridian transits (manual swephprg3 chapter 8).
// geopos: [longitude, latitude, height in m] of the observer.
// The meaning of every element of tret, attr and geopos is documented at
// each method, from manual sections 8.2 - 8.16.
part of 'ephemeris.dart';

/// Result of the eclipse and occultation searches.
///
/// The meaning of the elements of [tret] and [attr] depends on the
/// method; it is listed at each method ([EphemerisEclipses.solEclipseWhenGlob],
/// [EphemerisEclipses.solEclipseWhenLoc], [EphemerisEclipses.lunOccultWhenGlob],
/// [EphemerisEclipses.lunOccultWhenLoc], [EphemerisEclipses.lunEclipseWhen],
/// [EphemerisEclipses.lunEclipseWhenLoc]). All times are Julian days in UT; a
/// time that does not exist for this eclipse is 0.
/// {@category Other Functions}
class Eclipse {
  /// Type of the eclipse as bit flags: SE_ECL_TOTAL, SE_ECL_ANNULAR,
  /// SE_ECL_PARTIAL, SE_ECL_ANNULAR_TOTAL, SE_ECL_PENUMBRAL,
  /// SE_ECL_CENTRAL, SE_ECL_NONCENTRAL; for the local searches also the
  /// visibility bits SE_ECL_VISIBLE, SE_ECL_MAX_VISIBLE,
  /// SE_ECL_1ST_VISIBLE .. SE_ECL_4TH_VISIBLE. Test with `&`, e.g.
  /// `retflag & SE_ECL_TOTAL != 0`. 0 for an occultation search with
  /// `oneTry` that found no occultation.
  final int retflag;

  /// 10 times (Julian days in UT): contacts, maximum, begin and end of the
  /// phases; see the method.
  final List<double> tret;

  /// 20 attributes (magnitude, obscuration, azimuth and altitude, saros
  /// series, ...) for the local searches; null for the global ones. See
  /// the method.
  final List<double>? attr;
  Eclipse(this.retflag, this.tret, this.attr);
}

/// Result of [EphemerisEclipses.solEclipseWhere] and [EphemerisEclipses.lunOccultWhere].
/// {@category Other Functions}
class EclipseWhere {
  /// Type of the eclipse at that time: 0 if there is none, else
  /// SE_ECL_TOTAL, SE_ECL_ANNULAR or SE_ECL_PARTIAL, the first two
  /// combined with SE_ECL_CENTRAL or SE_ECL_NONCENTRAL (bit flags).
  final int retflag;

  /// Geographic position where the eclipse is central (or, if not
  /// central, maximal): `[0]` longitude, `[1]` latitude, in degrees; east and
  /// north positive. The limits of umbra and penumbra (C `geopos[2..9]`) are
  /// not implemented in the C library and therefore not returned.
  final List<double> geopos;

  /// 20 attributes at that place; see the method.
  final List<double> attr;
  EclipseWhere(this.retflag, this.geopos, this.attr);
}

/// Result of [EphemerisEclipses.solEclipseHow] and [EphemerisEclipses.lunEclipseHow].
/// {@category Other Functions}
class EclipseHow {
  /// Type of the eclipse: 0 if there is none (for a solar eclipse: none
  /// visible at the place), else SE_ECL_TOTAL, SE_ECL_ANNULAR,
  /// SE_ECL_PARTIAL or SE_ECL_PENUMBRAL (bit flags).
  final int retflag;

  /// 20 attributes; see the method.
  final List<double> attr;
  EclipseHow(this.retflag, this.attr);
}

/// Eclipse, phenomena and rising functions of [Ephemeris].
///
/// Times are Julian days in UT, input and output (manual 8.3: local
/// circumstances depend on the rotation of the Earth). `geopos` is
/// (longitude, latitude, height above sea in m), east and north positive.
/// Errors throw [SweException].
/// {@category Other Functions}
extension EphemerisEclipses on Ephemeris {
  // --- solar eclipses ---

  /// Next solar eclipse anywhere on Earth after [jdStartUt], or the
  /// previous one if [backward] (`swe_ctx_sol_eclipse_when_glob`, manual
  /// 8.3). [flags]: ephemeris flag. [eclType]: 0 for any eclipse, or a
  /// combination of SE_ECL_TOTAL, SE_ECL_ANNULAR, SE_ECL_PARTIAL,
  /// SE_ECL_ANNULAR_TOTAL, SE_ECL_CENTRAL, SE_ECL_NONCENTRAL; e.g. for a
  /// total eclipse `SE_ECL_TOTAL | SE_ECL_CENTRAL | SE_ECL_NONCENTRAL`.
  ///
  /// [Eclipse.tret]: `[0]` maximum, `[1]` eclipse at local apparent noon,
  /// `[2]` begin, `[3]` end, `[4]` begin of totality, `[5]` end of totality,
  /// `[6]` begin of the center line, `[7]` end of the center line; `[8]` and `[9]`
  /// (hybrid eclipse becomes total / annular again) are not implemented.
  /// [Eclipse.attr] is null.
  Eclipse solEclipseWhenGlob(double jdStartUt, int flags, {int eclType = 0, bool backward = false}) {
    return using((a) {
      final tret = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_sol_eclipse_when_glob(_p, jdStartUt, flags, eclType, tret, backward ? 1 : 0, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), null);
    });
  }

  /// Next solar eclipse visible at [geopos] after [jdStartUt], or the
  /// previous one if [backward] (`swe_ctx_sol_eclipse_when_loc`, manual
  /// 8.2).
  ///
  /// [Eclipse.retflag] also has the visibility bits (SE_ECL_VISIBLE,
  /// SE_ECL_MAX_VISIBLE, SE_ECL_1ST_VISIBLE .. SE_ECL_4TH_VISIBLE).
  /// [Eclipse.tret]: `[0]` maximum, `[1]` first contact, `[2]` second contact,
  /// `[3]` third contact, `[4]` fourth contact, `[5]` sunrise between first and
  /// fourth contact, `[6]` sunset between first and fourth contact.
  /// [Eclipse.attr]: as for [solEclipseHow], at the maximum.
  Eclipse solEclipseWhenLoc(double jdStartUt, int flags, List<double> geopos, {bool backward = false}) {
    return using((a) {
      final g = _dbl(a, geopos), tret = _dbl(a), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_sol_eclipse_when_loc(_p, jdStartUt, flags, g, tret, attr, backward ? 1 : 0, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), _list(attr, 20));
    });
  }

  /// Where on Earth a solar eclipse is central at [jdUt] (or maximal, if
  /// it is not central) (`swe_ctx_sol_eclipse_where`, manual 8.5).
  /// [EclipseWhere.retflag] is 0 if there is no solar eclipse at [jdUt].
  ///
  /// [EclipseWhere.attr]: as for [solEclipseHow], at that place, except
  /// `[7]` the angular distance of the Moon from the Sun in degrees.
  EclipseWhere solEclipseWhere(double jdUt, int flags) {
    return using((a) {
      final g = _dbl(a), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_sol_eclipse_where(_p, jdUt, flags, g, attr, serr);
      _check(ret, serr);
      return EclipseWhere(ret, _list(g, 2), _list(attr, 20));
    });
  }

  /// Circumstances of a solar eclipse at [geopos] and [jdUt]
  /// (`swe_ctx_sol_eclipse_how`, manual 8.4). [EclipseHow.retflag] is 0 if
  /// no eclipse is visible at that place.
  ///
  /// [EclipseHow.attr]:
  /// - `[0]` fraction of the solar diameter covered by the Moon; for total
  ///   and annular eclipses the magnitude according to IMCCE
  /// - `[1]` ratio of the lunar diameter to the solar one
  /// - `[2]` fraction of the solar disc covered by the Moon (obscuration);
  ///   for total eclipses the ratio of the disc areas (more than 1)
  /// - `[3]` diameter of the core shadow in km
  /// - `[4]` azimuth of the Sun
  /// - `[5]` true altitude of the Sun above the horizon
  /// - `[6]` apparent altitude of the Sun above the horizon
  /// - `[7]` elongation of the Moon in degrees
  /// - `[8]` magnitude according to NASA, as in its catalogs: `[1]` for
  ///   central total and annular eclipses, else the fraction of the solar
  ///   diameter covered
  /// - `[9]` saros series number, -99999999 if not available
  /// - `[10]` member number in the saros series, -99999999 if not available
  ///
  /// As in NASA's catalogs, the umbral quantities (`[1]`, `[3]`, the type,
  /// second and third contact) use 0.99916 times the lunar radius of
  /// 1738.15 km, the penumbral ones (`[0]`, `[2]`, first and fourth contact)
  /// the full radius (manual 8.2).
  EclipseHow solEclipseHow(double jdUt, int flags, List<double> geopos) {
    return using((a) {
      final g = _dbl(a, geopos), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_sol_eclipse_how(_p, jdUt, flags, g, attr, serr);
      _check(ret, serr);
      return EclipseHow(ret, _list(attr, 20));
    });
  }

  // --- occultations by the Moon (body or star) ---

  /// Next occultation of [body] or [star] by the Moon anywhere on Earth
  /// after [jdStartUt], or the previous one if [backward]
  /// (`swe_ctx_lun_occult_when_glob`, manual 8.7). [star]: a fixed star
  /// name as for [EphemerisStars.fixstar2Ut]; null or empty to use [body].
  /// [eclType] as for [solEclipseWhenGlob].
  ///
  /// The search continues until it finds an occultation, for bodies with
  /// a latitude above 5 degrees possibly until the end of the ephemeris.
  /// With [oneTry] (C: `backward |= SE_ECL_ONE_TRY`) it checks only the
  /// next conjunction of the Moon with the object: if that is no
  /// occultation, [Eclipse.retflag] is 0 and `tret[0]` is the time of the
  /// conjunction (manual 8.6). To find all events in a time range, call
  /// it in a loop with the start time `tret[0]` + 2.
  ///
  /// [Eclipse.tret] as for [solEclipseWhenGlob]; [Eclipse.attr] is null.
  Eclipse lunOccultWhenGlob(double jdStartUt, int body, int flags,
      {String? star, int eclType = 0, bool backward = false, bool oneTry = false}) {
    return using((a) {
      final s = _starOrNull(a, star), tret = _dbl(a);
      final serr = _serr(a);
      final bw = (backward ? 1 : 0) | (oneTry ? SE_ECL_ONE_TRY : 0);
      final ret = c.swe_ctx_lun_occult_when_glob(_p, jdStartUt, body, s, flags, eclType, tret, bw, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), null);
    });
  }

  /// Next occultation of [body] or [star] by the Moon visible at [geopos]
  /// (`swe_ctx_lun_occult_when_loc`, manual 8.6). [star], [backward] and
  /// [oneTry] as for [lunOccultWhenGlob].
  ///
  /// [Eclipse.tret]: `[0]` maximum, `[1]` first contact, `[2]` second contact,
  /// `[3]` third contact, `[4]` fourth contact (`[5]`, `[6]` not implemented).
  /// [Eclipse.attr]: `[0]` fraction of the object's diameter covered by the
  /// Moon (magnitude), `[1]` ratio of the lunar diameter to the object's,
  /// `[2]` fraction of the object's disc covered (obscuration), `[3]`
  /// diameter of the core shadow in km, `[4]` azimuth, `[5]` true altitude,
  /// `[6]` apparent altitude of the object, `[7]` elongation of the Moon in
  /// degrees.
  Eclipse lunOccultWhenLoc(double jdStartUt, int body, int flags, List<double> geopos,
      {String? star, bool backward = false, bool oneTry = false}) {
    return using((a) {
      final s = _starOrNull(a, star), g = _dbl(a, geopos), tret = _dbl(a), attr = _dbl(a);
      final serr = _serr(a);
      final bw = (backward ? 1 : 0) | (oneTry ? SE_ECL_ONE_TRY : 0);
      final ret = c.swe_ctx_lun_occult_when_loc(_p, jdStartUt, body, s, flags, g, tret, attr, bw, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), _list(attr, 20));
    });
  }

  /// Where on Earth the occulted object is in the middle of the lunar disc
  /// (or closest to it) at [jdUt] (`swe_ctx_lun_occult_where`, manual
  /// 8.8). [EclipseWhere.retflag] is 0 if there is no occultation.
  ///
  /// [EclipseWhere.attr]: `[0]` fraction of the object's diameter covered
  /// by the Moon (magnitude), `[1]` ratio of the lunar diameter to the
  /// object's, `[2]` fraction of the object's disc covered (obscuration;
  /// for total occultations the ratio of the disc areas), `[3]` diameter of
  /// the core shadow in km, `[4]` azimuth, `[5]` true altitude, `[6]` apparent
  /// altitude of the object, `[7]` angular distance of the Moon from the
  /// object in degrees.
  EclipseWhere lunOccultWhere(double jdUt, int body, int flags, {String? star}) {
    return using((a) {
      final s = _starOrNull(a, star), g = _dbl(a), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_lun_occult_where(_p, jdUt, body, s, flags, g, attr, serr);
      _check(ret, serr);
      return EclipseWhere(ret, _list(g, 2), _list(attr, 20));
    });
  }

  // --- lunar eclipses ---

  /// Next lunar eclipse after [jdStartUt], or the previous one if
  /// [backward] (`swe_ctx_lun_eclipse_when`, manual 8.10). [eclType]: 0
  /// for any eclipse, or SE_ECL_TOTAL, SE_ECL_PARTIAL, SE_ECL_PENUMBRAL.
  ///
  /// [Eclipse.tret]: `[0]` maximum, `[1]` unused, `[2]` begin of the partial
  /// phase, `[3]` end of the partial phase, `[4]` begin of totality, `[5]` end
  /// of totality, `[6]` begin of the penumbral phase, `[7]` end of the
  /// penumbral phase. [Eclipse.attr] is null.
  Eclipse lunEclipseWhen(double jdStartUt, int flags, {int eclType = 0, bool backward = false}) {
    return using((a) {
      final tret = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_lun_eclipse_when(_p, jdStartUt, flags, eclType, tret, backward ? 1 : 0, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), null);
    });
  }

  /// Next lunar eclipse visible at [geopos] (`swe_ctx_lun_eclipse_when_loc`,
  /// manual 8.9).
  ///
  /// [Eclipse.tret]: `[0]` - `[7]` as for [lunEclipseWhen], `[8]` moonrise and
  /// `[9]` moonset, if they occur during the eclipse.
  /// [Eclipse.attr]: as for [lunEclipseHow], with `[4]` - `[6]` azimuth, true
  /// and apparent altitude of the Moon at the maximum.
  Eclipse lunEclipseWhenLoc(double jdStartUt, int flags, List<double> geopos, {bool backward = false}) {
    return using((a) {
      final g = _dbl(a, geopos), tret = _dbl(a), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_lun_eclipse_when_loc(_p, jdStartUt, flags, g, tret, attr, backward ? 1 : 0, serr);
      _check(ret, serr);
      return Eclipse(ret, _list(tret, 10), _list(attr, 20));
    });
  }

  /// Circumstances of a lunar eclipse at [jdUt] (`swe_ctx_lun_eclipse_how`,
  /// manual 8.11). [EclipseHow.retflag] is 0 if there is no eclipse.
  ///
  /// [EclipseHow.attr]: `[0]` umbral magnitude, `[1]` penumbral magnitude,
  /// `[4]` - `[6]` azimuth, true and apparent altitude of the Moon (not
  /// implemented in this function, see [lunEclipseWhenLoc]), `[7]` distance
  /// of the Moon from opposition in degrees, `[8]` eclipse magnitude (= `[0]`),
  /// `[9]` saros series number and `[10]` member number in the series
  /// (-99999999 if not available).
  EclipseHow lunEclipseHow(double jdUt, int flags, List<double> geopos) {
    return using((a) {
      final g = _dbl(a, geopos), attr = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_lun_eclipse_how(_p, jdUt, flags, g, attr, serr);
      _check(ret, serr);
      return EclipseHow(ret, _list(attr, 20));
    });
  }

  // --- phenomena (phase, elongation, magnitude) ---

  // common part of pheno and phenoUt
  List<double> _pheno(double jd, int body, int flags, bool ut) {
    return using((a) {
      final attr = _dbl(a);
      final serr = _serr(a);
      final ret = ut ? c.swe_ctx_pheno_ut(_p, jd, body, flags, attr, serr) : c.swe_ctx_pheno(_p, jd, body, flags, attr, serr);
      _check(ret, serr);
      return _list(attr, 20);
    });
  }

  /// Phenomena of a body for a Julian day in TT (`swe_ctx_pheno`, manual
  /// 8.13): a list of 20 doubles, of which are used `[0]` phase angle
  /// (Earth - body - Sun) in degrees, `[1]` phase (illuminated fraction of
  /// the disc), `[2]` elongation in degrees, `[3]` apparent diameter of the
  /// disc in degrees, `[4]` apparent magnitude. For the Moon, the magnitude
  /// considers only its phase and its distances from Earth and Sun.
  /// [flags] may contain SEFLG_TRUEPOS, SEFLG_HELCTR.
  List<double> pheno(double jdEt, int body, int flags) => _pheno(jdEt, body, flags, false);

  /// As [pheno] for a Julian day in UT (`swe_ctx_pheno_ut`).
  List<double> phenoUt(double jdUt, int body, int flags) => _pheno(jdUt, body, flags, true);

  // --- horizon coordinates ---

  /// Temperature lapse rate dT/dh in K/m for the apparent altitude of
  /// [azalt] (`swe_ctx_set_lapse_rate`, manual 8.14; default 0.0065).
  void setLapseRate(double lapseRate) => c.swe_ctx_set_lapse_rate(_p, lapseRate);

  /// Horizontal coordinates of a position (`swe_ctx_azalt`, manual 8.14).
  /// [calcFlag] SE_ECL2HOR: [xin] is (ecliptic longitude, latitude,
  /// distance); SE_EQU2HOR: (right ascension, declination, distance)
  /// (distance not needed). [atpress] in hPa (0: estimated from the
  /// height in `geopos[2]` and [attemp]), [attemp] in degrees C.
  ///
  /// Returns `[0]` azimuth in degrees, measured from the south point to the
  /// west, `[1]` true altitude, `[2]` apparent (refracted) altitude above the
  /// horizon in degrees.
  List<double> azalt(double jdUt, int calcFlag, List<double> geopos, double atpress, double attemp, List<double> xin) {
    return using((a) {
      final g = _dbl(a, geopos), x = _dbl(a, xin), xaz = _dbl(a);
      c.swe_ctx_azalt(_p, jdUt, calcFlag, g, atpress, attemp, x, xaz);
      return _list(xaz, 3);
    });
  }

  /// Ecliptic or equatorial coordinates from horizontal ones
  /// (`swe_ctx_azalt_rev`, manual 8.15): [xin] is (azimuth, true
  /// altitude) as returned by [azalt] (for an apparent altitude, convert
  /// it first with [refrac]). [calcFlag] SE_HOR2ECL: returns (ecliptic
  /// longitude, latitude); SE_HOR2EQU: (right ascension, declination).
  List<double> azaltRev(double jdUt, int calcFlag, List<double> geopos, List<double> xin) {
    return using((a) {
      final g = _dbl(a, geopos), x = _dbl(a, xin), xout = _dbl(a);
      c.swe_ctx_azalt_rev(_p, jdUt, calcFlag, g, x, xout);
      return _list(xout, 2);
    });
  }

  // --- risings, settings, meridian transits ---

  /// Time (Julian day in UT) of the next rising, setting or meridian
  /// transit of [body] or [star] after [jdUt] (`swe_ctx_rise_trans`,
  /// manual 8.12). Null if a rising or setting does not exist because the
  /// object is circumpolar (C return -2).
  ///
  /// [epheflag]: ephemeris flag. [rsmi]: SE_CALC_RISE, SE_CALC_SET,
  /// SE_CALC_MTRANSIT (upper meridian transit) or SE_CALC_ITRANSIT (lower
  /// one); a rising or setting can be combined with SE_BIT_DISC_CENTER,
  /// SE_BIT_DISC_BOTTOM, SE_BIT_NO_REFRACTION, SE_BIT_CIVIL_TWILIGHT,
  /// SE_BIT_NAUTIC_TWILIGHT, SE_BIT_ASTRO_TWILIGHT,
  /// SE_BIT_GEOCTR_NO_ECL_LAT, SE_BIT_FIXED_DISC_SIZE,
  /// SE_BIT_HINDU_RISING. [atpress] in hPa (0: estimated from the height
  /// in `geopos[2]` and [attemp]), [attemp] in degrees C.
  double? riseTrans(double jdUt, int body, int epheflag, int rsmi, List<double> geopos,
      {String? star, double atpress = 0, double attemp = 0}) {
    return using((a) {
      final s = _starOrNull(a, star), g = _dbl(a, geopos), tret = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_rise_trans(_p, jdUt, body, s, epheflag, rsmi, g, atpress, attemp, tret, serr);
      if (ret == -2) return null;
      _check(ret, serr);
      return tret.value;
    });
  }

  /// As [riseTrans] for a local horizon at the height [horhgt] in degrees
  /// at the point where the object rises or sets
  /// (`swe_ctx_rise_trans_true_hor`, manual 8.12).
  double? riseTransTrueHor(double jdUt, int body, int epheflag, int rsmi, List<double> geopos, double horhgt,
      {String? star, double atpress = 0, double attemp = 0}) {
    return using((a) {
      final s = _starOrNull(a, star), g = _dbl(a, geopos), tret = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_rise_trans_true_hor(_p, jdUt, body, s, epheflag, rsmi, g, atpress, attemp, horhgt, tret, serr);
      if (ret == -2) return null;
      _check(ret, serr);
      return tret.value;
    });
  }
}
