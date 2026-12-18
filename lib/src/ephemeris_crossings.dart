// Crossings of the Sun, Moon and planets over a longitude (manual
// swephprg3 chapter 4). The C functions of Sun and Moon return a time
// before the start time on error (manual 4); this binding throws then.
part of 'ephemeris.dart';

/// Crossing functions of [Ephemeris] (manual 4).
///
/// [flags]: ephemeris flag; useful bits are SEFLG_TRUEPOS, SEFLG_NONUT and
/// SEFLG_EQUATORIAL (then x2cross is a right ascension). The searches of
/// Sun and Moon go forward in time and are precise to 0.001 arcsec. An
/// error (in C: a result before the start time) throws [SweException]. A
/// time in UT is UT1: convert it to a UTC date with
/// [EphemerisTime.jdut1ToUtc], a time in TT with [EphemerisTime.jdetToUtc].
/// {@category Other Functions}
extension EphemerisCrossings on Ephemeris {
  // checks the result of solcross/mooncross: a time before the start is an error
  double _crossing(double jx, double start, Pointer<Char> serr) {
    if (jx < start) throw SweException(-1, _text(serr) ?? 'crossing not found');
    return jx;
  }

  /// Next time (Julian day in TT) after [jdEt] at which the Sun crosses the
  /// ecliptic longitude [x2cross] in degrees (`swe_ctx_solcross`).
  double solcross(double x2cross, double jdEt, int flags) {
    return using((a) {
      final serr = _serr(a);
      return _crossing(c.swe_ctx_solcross(_p, x2cross, jdEt, flags, serr), jdEt, serr);
    });
  }

  /// As [solcross] with Julian days in UT (`swe_ctx_solcross_ut`).
  double solcrossUt(double x2cross, double jdUt, int flags) {
    return using((a) {
      final serr = _serr(a);
      return _crossing(c.swe_ctx_solcross_ut(_p, x2cross, jdUt, flags, serr), jdUt, serr);
    });
  }

  /// Next time (Julian day in TT) after [jdEt] at which the Moon crosses
  /// the ecliptic longitude [x2cross] in degrees (`swe_ctx_mooncross`).
  double mooncross(double x2cross, double jdEt, int flags) {
    return using((a) {
      final serr = _serr(a);
      return _crossing(c.swe_ctx_mooncross(_p, x2cross, jdEt, flags, serr), jdEt, serr);
    });
  }

  /// As [mooncross] with Julian days in UT (`swe_ctx_mooncross_ut`).
  double mooncrossUt(double x2cross, double jdUt, int flags) {
    return using((a) {
      final serr = _serr(a);
      return _crossing(c.swe_ctx_mooncross_ut(_p, x2cross, jdUt, flags, serr), jdUt, serr);
    });
  }

  // common part of mooncrossNode and mooncrossNodeUt
  ({double jd, double lon, double lat}) _node(double jd, int flags, bool ut) {
    return using((a) {
      final lon = a<Double>(), lat = a<Double>();
      lon.value = 0;
      lat.value = 0;
      final serr = _serr(a);
      final jx = ut
          ? c.swe_ctx_mooncross_node_ut(_p, jd, flags, lon, lat, serr)
          : c.swe_ctx_mooncross_node(_p, jd, flags, lon, lat, serr);
      return (jd: _crossing(jx, jd, serr), lon: lon.value, lat: lat.value);
    });
  }

  /// Next crossing of the Moon over its true node, i.e. through the
  /// ecliptic, after [jdEt] (`swe_ctx_mooncross_node`): `jd` the time
  /// (Julian day in TT), `lon` and `lat` the Moon's ecliptic longitude and
  /// latitude then, in degrees (`lat` very close to 0).
  ({double jd, double lon, double lat}) mooncrossNode(double jdEt, int flags) => _node(jdEt, flags, false);

  /// As [mooncrossNode] with Julian days in UT (`swe_ctx_mooncross_node_ut`).
  ({double jd, double lon, double lat}) mooncrossNodeUt(double jdUt, int flags) => _node(jdUt, flags, true);

  // common part of helioCross and helioCrossUt
  double _helio(int body, double x2cross, double jd, int flags, int dir, bool ut) {
    return using((a) {
      final jx = a<Double>();
      jx.value = 0;
      final serr = _serr(a);
      final ret = ut
          ? c.swe_ctx_helio_cross_ut(_p, body, x2cross, jd, flags, dir, jx, serr)
          : c.swe_ctx_helio_cross(_p, body, x2cross, jd, flags, dir, jx, serr);
      _check(ret, serr);
      return jx.value;
    });
  }

  /// Time (Julian day in TT) at which [body] crosses the heliocentric
  /// longitude [x2cross] in degrees, after [jdEt] if [dir] >= 0, before it
  /// if [dir] < 0 (`swe_ctx_helio_cross`). Only bodies with a heliocentric
  /// orbit are possible; there are no functions for geocentric crossings
  /// of the planets (manual 4).
  double helioCross(int body, double x2cross, double jdEt, int flags, {int dir = 1}) =>
      _helio(body, x2cross, jdEt, flags, dir, false);

  /// As [helioCross] with Julian days in UT (`swe_ctx_helio_cross_ut`).
  double helioCrossUt(int body, double x2cross, double jdUt, int flags, {int dir = 1}) =>
      _helio(body, x2cross, jdUt, flags, dir, true);
}
