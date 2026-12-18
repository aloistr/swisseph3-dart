// Nodes, apsides and orbital elements (manual swephprg3 chapter 7).
part of 'ephemeris.dart';

/// Result of [EphemerisOrbits.nodAps] and [EphemerisOrbits.nodApsUt]: four
/// positions of 6 doubles each, in the same form as [Calc.xx]
/// (longitude, latitude, distance, and their speeds; or the equatorial or
/// rectangular form chosen by the flags).
/// {@category Other Functions}
class NodesApsides {
  /// Ascending node.
  final List<double> ascending;

  /// Descending node.
  final List<double> descending;

  /// Perihelion.
  final List<double> perihelion;

  /// Aphelion; with SE_NODBIT_FOPOINT the second
  /// focal point of the orbital ellipse instead.
  final List<double> aphelion;
  NodesApsides(this.ascending, this.descending, this.perihelion, this.aphelion);
}

/// Orbit functions of [Ephemeris] (manual 7). Errors throw [SweException].
/// {@category Other Functions}
extension EphemerisOrbits on Ephemeris {
  // common part of nodAps and nodApsUt
  NodesApsides _nodAps(double jd, int body, int flags, int method, bool ut) {
    return using((a) {
      final n = _dbl(a), d = _dbl(a), p = _dbl(a), ap = _dbl(a);
      final serr = _serr(a);
      final ret = ut
          ? c.swe_ctx_nod_aps_ut(_p, jd, body, flags, method, n, d, p, ap, serr)
          : c.swe_ctx_nod_aps(_p, jd, body, flags, method, n, d, p, ap, serr);
      _check(ret, serr);
      return NodesApsides(_list(n, 6), _list(d, 6), _list(p, 6), _list(ap, 6));
    });
  }

  /// Nodes and apsides of a body for a Julian day in TT (`swe_ctx_nod_aps`,
  /// manual 7.1). [flags] as for [Ephemeris.calc] (ephemeris, center,
  /// speed, nutation etc.). [method]:
  /// - SE_NODBIT_MEAN (or 0): mean nodes and apsides for the Moon and
  ///   Mercury - Neptune, osculating ones for Pluto and the asteroids;
  /// - SE_NODBIT_OSCU: osculating ones for all bodies;
  /// - SE_NODBIT_OSCU_BAR: osculating ones, for the planets beyond Jupiter
  ///   from barycentric position and speed; combined with SE_NODBIT_MEAN,
  ///   mean ones for Mercury - Neptune;
  /// - SE_NODBIT_FOPOINT can be added to any of them: the second focal
  ///   point instead of the aphelion.
  ///
  /// With SEFLG_J2000 the nodes are those on the ecliptic of date, in
  /// J2000 coordinates (their latitude is not 0).
  NodesApsides nodAps(double jdEt, int body, int flags, int method) => _nodAps(jdEt, body, flags, method, false);

  /// As [nodAps] for a Julian day in UT (`swe_ctx_nod_aps_ut`).
  NodesApsides nodApsUt(double jdUt, int body, int flags, int method) => _nodAps(jdUt, body, flags, method, true);

  /// Osculating orbital elements (Kepler elements) of a planet, the
  /// Earth-Moon barycenter or an asteroid, relative to the mean ecliptic
  /// J2000 (`swe_ctx_get_orbital_elements`, manual 7.2). Throws for the Sun,
  /// the lunar nodes and the apsides. [flags]: ephemeris flag; SEFLG_HELCTR
  /// (default) or SEFLG_BARYCTR (only for planets beyond Jupiter);
  /// SEFLG_ORBEL_AA to sum all masses inside the orbit (method of the
  /// Astronomical Almanac). For the Moon the elements are geocentric.
  ///
  /// Returns 50 doubles, of which are used: `[0]` semimajor axis, `[1]`
  /// eccentricity, `[2]` inclination, `[3]` longitude of the ascending node,
  /// `[4]` argument of the periapsis, `[5]` longitude of the periapsis, `[6]`
  /// mean anomaly at epoch, `[7]` true anomaly at epoch, `[8]` eccentric
  /// anomaly at epoch, `[9]` mean longitude at epoch, `[10]` sidereal orbital
  /// period in tropical years, `[11]` mean daily motion, `[12]` tropical
  /// period in years, `[13]` synodic period in days (negative for inner
  /// planets, Aten asteroids and the Moon), `[14]` time of perihelion
  /// passage, `[15]` perihelion distance, `[16]` aphelion distance.
  ///
  /// Not for ephemerides of perihelia, aphelia or nodes: the perihelion is
  /// measured on the orbit, not on the ecliptic, and the nodes are not
  /// precessed; use [nodAps] for those.
  List<double> getOrbitalElements(double jdEt, int body, int flags) {
    return using((a) {
      final dret = _dbl(a);
      final serr = _serr(a);
      _check(c.swe_ctx_get_orbital_elements(_p, jdEt, body, flags, dret, serr), serr);
      return _list(dret, 50);
    });
  }

  /// Maximum possible, minimum possible and current true distance of a
  /// planet, the Earth-Moon barycenter or an asteroid
  /// (`swe_ctx_orbit_max_min_true_distance`, manual 7.3). Geocentric, or
  /// heliocentric with SEFLG_HELCTR in [flags]; heliocentric is based on
  /// the momentary Kepler ellipse of the body, geocentric on those of the
  /// body and the Earth-Moon barycenter (more expensive).
  ({double max, double min, double distance}) orbitMaxMinTrueDistance(double jdEt, int body, int flags) {
    return using((a) {
      final dmax = a<Double>(), dmin = a<Double>(), dtrue = a<Double>();
      dmax.value = 0;
      dmin.value = 0;
      dtrue.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_orbit_max_min_true_distance(_p, jdEt, body, flags, dmax, dmin, dtrue, serr), serr);
      return (max: dmax.value, min: dmin.value, distance: dtrue.value);
    });
  }
}
