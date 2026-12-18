// Heliacal events and visibility (manual swephprg3 8.17-8.19).
// dgeo: [longitude, latitude, height in m]; datm: 4 doubles (pressure,
// temperature, humidity, extinction or meteorological range); dobs: 6
// doubles (observer age, Snellen ratio, optical instrument); details in
// manual 8.17. The C functions copy datm and dobs before setting defaults
// (swehel.c, since 3.02), so the lists given here stay unchanged.
part of 'ephemeris.dart';

/// Heliacal functions of [Ephemeris] (manual 8.17 - 8.19).
///
/// [object]: a planet name (e.g. "venus") or a fixed star name as for
/// [EphemerisStars.fixstar2Ut]. Times are Julian days in UT.
///
/// `dgeo`: `[0]` geographic longitude, `[1]` latitude (east and north
/// positive), `[2]` height (eye height) above sea in m.
///
/// `datm` (4 doubles; all 0 for the defaults): `[0]` pressure in hPa
/// (default 1013.25), `[1]` temperature in degrees C (default 15), `[2]`
/// relative humidity in % (default 40), `[3]` if >= 1 the meteorological
/// range in km, if between 0 and 1 the total atmospheric extinction
/// coefficient, if 0 computed from `[0]` - `[2]`. The defaults are adjusted
/// for the height of the observer.
///
/// `dobs` (6 doubles): `[0]` age of the observer in years (default 36), `[1]`
/// Snellen ratio of the eyes (default 1 = normal); only with
/// SE_HELFLAG_OPTICAL_PARAMS: `[2]` 0 monocular, 1 binocular, `[3]` telescope
/// magnification (0 naked eye, binocular; 1 naked eye), `[4]` optical
/// aperture in mm, `[5]` optical transmission.
///
/// `helflag`: ephemeris flag, plus SE_HELFLAG_OPTICAL_PARAMS,
/// SE_HELFLAG_NO_DETAILS (date only, faster), SE_HELFLAG_VISLIM_DARK (as
/// if the Sun were at the nadir), SE_HELFLAG_VISLIM_NOMOON (as if the
/// Moon were at the nadir). Other SE_HELFLAG bits are for tests only.
/// The lists given stay unchanged. Errors throw [SweException].
/// {@category Other Functions}
extension EphemerisHeliacal on Ephemeris {
  /// Next heliacal event of [object] after [jdStartUt]
  /// (`swe_ctx_heliacal_ut`, manual 8.17). Works between the latitudes
  /// 60 S and 60 N; throws beyond 90 - obliquity - 0.6 degrees.
  /// [eventType]: SE_HELIACAL_RISING (morning first), SE_HELIACAL_SETTING
  /// (evening last), SE_EVENING_FIRST, SE_MORNING_LAST (the last two for
  /// Mercury, Venus and the Moon only).
  ///
  /// Returns `[0]` start of visibility, `[1]` optimum visibility, `[2]` end of
  /// visibility (Julian days in UT; `[1]` and `[2]` are 0 if helflag >=
  /// SE_HELFLAG_AV).
  List<double> heliacalUt(double jdStartUt, List<double> dgeo, List<double> datm, List<double> dobs,
      String object, int eventType, int helflag) {
    return using((a) {
      final g = _dbl(a, dgeo), at = _dbl(a, datm), ob = _dbl(a, dobs), dret = _dbl(a);
      final s = _star(a, object);
      final serr = _serr(a);
      _check(c.swe_ctx_heliacal_ut(_p, jdStartUt, g, at, ob, s, eventType, helflag, dret, serr), serr);
      return _list(dret, 3);
    });
  }

  /// Data of a heliacal event at [jdUt] as found by [heliacalUt]
  /// (`swe_ctx_heliacal_pheno_ut`, manual 8.19), mostly for tests. Returns
  /// 50 doubles (deg = degrees, JD = Julian day):
  /// `[0]` topocentric altitude of the object (unrefracted, deg),
  /// `[1]` apparent altitude of the object (refracted, deg),
  /// `[2]` geocentric altitude of the object (deg), `[3]` azimuth of the
  /// object (deg), `[4]` topocentric altitude of the Sun (deg), `[5]` azimuth
  /// of the Sun (deg), `[6]` actual topocentric arcus visionis (deg),
  /// `[7]` actual geocentric arcus visionis (deg), `[8]` actual difference of
  /// the azimuths of object and Sun (deg), `[9]` actual longitude difference
  /// of object and Sun (deg), `[10]` extinction coefficient, `[11]` smallest
  /// topocentric arcus visionis (deg), `[12]` first time the object is
  /// visible, `[13]` optimum time, `[14]` last time, according to VR (JD),
  /// `[15]` best time according to Yallop (JD), `[16]` crescent width of the
  /// Moon (deg), `[17]` q-test value of Yallop, `[18]` q-test criterion of
  /// Yallop, `[19]` parallax of the object (deg), `[20]` magnitude of the
  /// object, `[21]` rise or set time of the object (JD), `[22]` rise or set
  /// time of the Sun (JD), `[23]` `[21]` minus `[22]` (days), `[24]` duration of
  /// visibility (days), `[25]` crescent length of the Moon (deg), `[26]` and
  /// `[28]` CVAact (deg), `[27]` illumination (%), `[29]` MSk.
  List<double> heliacalPhenoUt(double jdUt, List<double> dgeo, List<double> datm, List<double> dobs,
      String object, int eventType, int helflag) {
    return using((a) {
      final g = _dbl(a, dgeo), at = _dbl(a, datm), ob = _dbl(a, dobs), darr = _dbl(a);
      final s = _star(a, object);
      final serr = _serr(a);
      _check(c.swe_ctx_heliacal_pheno_ut(_p, jdUt, g, at, ob, s, eventType, helflag, darr, serr), serr);
      return _list(darr, 50);
    });
  }

  /// Limiting visual magnitude for the visibility of [object] at [jdUt]
  /// (`swe_ctx_vis_limit_mag`, manual 8.18): the object is visible if its
  /// magnitude (e.g. from [EphemerisEclipses.phenoUt]) is smaller.
  ///
  /// `retflag`: -2 object below the horizon, else 0 photopic vision, with
  /// bit 1 scotopic vision, with bit 2 near the limit photopic/scotopic.
  /// `dret`: `[0]` limiting visual magnitude, `[1]` altitude and `[2]` azimuth
  /// of the object, `[3]` altitude and `[4]` azimuth of the Sun, `[5]` altitude
  /// and `[6]` azimuth of the Moon, `[7]` magnitude of the object (degrees).
  ({int retflag, List<double> dret}) visLimitMag(double jdUt, List<double> dgeo, List<double> datm, List<double> dobs,
      String object, int helflag) {
    return using((a) {
      final g = _dbl(a, dgeo), at = _dbl(a, datm), ob = _dbl(a, dobs), dret = _dbl(a);
      final s = _star(a, object);
      final serr = _serr(a);
      final ret = c.swe_ctx_vis_limit_mag(_p, jdUt, g, at, ob, s, helflag, dret, serr);
      if (ret != -2) _check(ret, serr);
      return (retflag: ret, dret: _list(dret, 8));
    });
  }

  /// Heliacal angle (`swe_ctx_heliacal_angle`; not described in the
  /// manual). Returns 3 doubles (swehel.c HeliacalAngle(), general case;
  /// for some objects it uses a simpler formula): `[0]` the
  /// altitude of the object (searched between 2 and 20 degrees) at which
  /// the topocentric arcus visionis is smallest, `[1]` that arcus visionis,
  /// `[2]` `[0]` minus `[1]`.
  List<double> heliacalAngle(double jdUt, List<double> dgeo, List<double> datm, List<double> dobs, int helflag,
      double mag, double aziObj, double aziSun, double aziMoon, double altMoon) {
    return using((a) {
      final g = _dbl(a, dgeo), at = _dbl(a, datm), ob = _dbl(a, dobs), dret = _dbl(a);
      final serr = _serr(a);
      _check(c.swe_ctx_heliacal_angle(_p, jdUt, g, at, ob, helflag, mag, aziObj, aziSun, aziMoon, altMoon, dret, serr), serr);
      return _list(dret, 3);
    });
  }

  /// Topocentric arcus visionis in degrees for an object of magnitude
  /// [mag] at the given azimuths and altitudes (`swe_ctx_topo_arcus_visionis`;
  /// not described in the manual; swehel.c TopoArcVisionis()).
  double topoArcusVisionis(double jdUt, List<double> dgeo, List<double> datm, List<double> dobs, int helflag,
      double mag, double aziObj, double altObj, double aziSun, double aziMoon, double altMoon) {
    return using((a) {
      final g = _dbl(a, dgeo), at = _dbl(a, datm), ob = _dbl(a, dobs), dret = _dbl(a);
      final serr = _serr(a);
      _check(c.swe_ctx_topo_arcus_visionis(_p, jdUt, g, at, ob, helflag, mag, aziObj, altObj, aziSun, aziMoon, altMoon, dret, serr), serr);
      return dret.value;
    });
  }
}
