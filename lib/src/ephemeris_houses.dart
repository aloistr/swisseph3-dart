// Houses (manual swephprg3 chapter 15). The C house functions return an
// error at polar latitudes, where they compute Porphyry instead.
part of 'ephemeris.dart';

/// Result of the house functions (manual 15).
/// {@category Calculating a Chart}
class Houses {
  /// House cusps in degrees, numbered as in C: `cusps[1]` = cusp of house
  /// 1 .. `cusps[12]` = cusp of house 12, `cusps[0]` = 0; 13 elements, 37
  /// for the Gauquelin sectors 'G' (36 sectors, numbered clockwise).
  final List<double> cusps;

  /// 10 points in degrees; index them with the constants:
  /// - SE_ASC (0) Ascendant
  /// - SE_MC (1) Midheaven
  /// - SE_ARMC (2) ARMC (sidereal time in degrees)
  /// - SE_VERTEX (3) Vertex
  /// - SE_EQUASC (4) "equatorial ascendant"
  /// - SE_COASC1 (5) "co-ascendant" (Walter Koch)
  /// - SE_COASC2 (6) "co-ascendant" (Michael Munkasey)
  /// - SE_POLASC (7) "polar ascendant" (Michael Munkasey)
  /// - 8 unused (0)
  /// - 9 for Sunshine houses ('I', 'i') the declination of the Sun used,
  ///   else 0 (swehouse.c).
  final List<double> ascmc;

  /// Daily motions of the cusps, numbered as [cusps]; only from
  /// [EphemerisHouses.housesEx2] and [EphemerisHouses.housesArmcEx2]. They
  /// are the motions caused by the rotation of the Earth (ARMC), with the
  /// obliquity and, for Sunshine houses, the declination of the Sun held
  /// fixed (manual 15.4).
  final List<double>? cuspSpeed;

  /// Daily motions of the points of [ascmc], same index; only from
  /// [EphemerisHouses.housesEx2] and [EphemerisHouses.housesArmcEx2].
  final List<double>? ascmcSpeed;

  /// True if the C function returned an error and computed Porphyry houses
  /// instead of the system asked for: Placidus, Koch and the Gauquelin
  /// sectors cannot be computed beyond the polar circle, and Sunshine
  /// houses fail e.g. outside the range of the solar ephemeris (manual
  /// 15.4). The cusps are then Porphyry cusps.
  final bool porphyryFallback;

  /// Error or warning text of the library; only from
  /// [EphemerisHouses.housesEx2] and [EphemerisHouses.housesArmcEx2]; null
  /// if none.
  final String? warning;
  Houses(this.cusps, this.ascmc, this.porphyryFallback, {this.cuspSpeed, this.ascmcSpeed, this.warning});
}

// number of cusps of a house system: 36 for the Gauquelin sectors
int _ncusps(String hsys) => hsys == 'G' ? 36 : 12;

// cusps in C numbering: elements 0 .. n, element 0 set to 0
List<double> _cuspList(Pointer<Double> p, int n) => _list(p, n + 1)..[0] = 0.0;

// ascmc input of the ARMC functions: ascmc[9] carries the declination of
// the Sun for Sunshine houses (manual 15.4, swehouse.c)
Pointer<Double> _ascmcIn(Arena a, String hsys, double? sunDeclination) {
  if ((hsys == 'I' || hsys == 'i') && sunDeclination == null) {
    throw ArgumentError('Sunshine houses need sunDeclination');
  }
  return _dbl(a, [for (var i = 0; i < 9; i++) 0.0, sunDeclination ?? 0.0]);
}

/// House functions of [Ephemeris] (manual 15, 16).
///
/// [hsys] is the house system letter, see [houseName]: 'P' Placidus, 'K'
/// Koch, 'O' Porphyry, 'R' Regiomontanus, 'C' Campanus, 'A' or 'E' Equal
/// (cusp 1 is the Ascendant), 'W' Whole sign, 'B' Alcabitus, 'Y' APC,
/// 'X' Axial rotation (Meridian, Zariel), 'H' Azimuthal (horizontal), 'F'
/// Carter "Poli-Equatorial", 'D' Equal MC (cusp 10 is MC), 'N' Equal/1 =
/// Aries, 'G' Gauquelin sectors, 'I' Sunshine (solution Treindl), 'i'
/// Sunshine (solution Makransky), 'U' Krusinski-Pisa-Goelzer, 'M'
/// Morinus, 'T' Polich/Page ("topocentric"), 'L' Pullen SD, 'Q' Pullen SR,
/// 'S' Sripati, 'V' Vehlow equal. Letter case counts; an unknown letter
/// gives Placidus without an error. Geographic longitude east and
/// latitude north are positive (manual 14). The Julian day is in UT
/// (UT1, see [EphemerisTime.utcToJd]).
/// {@category Calculating a Chart}
extension EphemerisHouses on Ephemeris {
  /// House cusps and points for a date and place (`swe_ctx_houses_ex`,
  /// manual 15.4). [flags]: 0 (tropical, true equator and equinox of
  /// date), SEFLG_SIDEREAL (sidereal houses, mode of
  /// [Ephemeris.setSidMode]), SEFLG_NONUT (mean equator and equinox),
  /// SEFLG_RADIANS.
  Houses houses(double jdUt, double geolat, double geolon, String hsys, {int flags = 0}) {
    return using((a) {
      final cusps = _dbl(a), ascmc = _dbl(a);
      final ret = c.swe_ctx_houses_ex(_p, jdUt, flags, geolat, geolon, hsys.codeUnitAt(0), cusps, ascmc);
      final n = _ncusps(hsys);
      return Houses(_cuspList(cusps, n), _list(ascmc, 10), ret < 0);
    });
  }

  /// As [houses] with flags 0 (`swe_ctx_houses`, manual 15.2).
  Houses housesPlain(double jdUt, double geolat, double geolon, String hsys) {
    return using((a) {
      final cusps = _dbl(a), ascmc = _dbl(a);
      final ret = c.swe_ctx_houses(_p, jdUt, geolat, geolon, hsys.codeUnitAt(0), cusps, ascmc);
      final n = _ncusps(hsys);
      return Houses(_cuspList(cusps, n), _list(ascmc, 10), ret < 0);
    });
  }

  /// As [houses], also with the daily motions of cusps and points
  /// ([Houses.cuspSpeed], [Houses.ascmcSpeed]) and the message of the
  /// library ([Houses.warning]) (`swe_ctx_houses_ex2`, manual 15.4).
  Houses housesEx2(double jdUt, double geolat, double geolon, String hsys, {int flags = 0}) {
    return using((a) {
      final cusps = _dbl(a), ascmc = _dbl(a), cs = _dbl(a), as = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_houses_ex2(_p, jdUt, flags, geolat, geolon, hsys.codeUnitAt(0), cusps, ascmc, cs, as, serr);
      final n = _ncusps(hsys);
      return Houses(_cuspList(cusps, n), _list(ascmc, 10), ret < 0,
          cuspSpeed: _cuspList(cs, n), ascmcSpeed: _list(as, 10), warning: _text(serr));
    });
  }

  /// Houses from a given [armc] in degrees, latitude and obliquity of the
  /// ecliptic [eps] in degrees, without a date (`swe_ctx_houses_armc`,
  /// manual 15.3), e.g. for a composite chart (composite ARMC, average
  /// eps of the two dates from [Ephemeris.calc] with SE_ECL_NUT).
  /// Sunshine houses ('I', 'i') need the declination of the Sun in degrees
  /// as [sunDeclination] (for a composite chart: the average of the two),
  /// else an [ArgumentError] is thrown.
  Houses housesArmc(double armc, double geolat, double eps, String hsys, {double? sunDeclination}) {
    return using((a) {
      final cusps = _dbl(a), ascmc = _ascmcIn(a, hsys, sunDeclination);
      final ret = c.swe_ctx_houses_armc(_p, armc, geolat, eps, hsys.codeUnitAt(0), cusps, ascmc);
      final n = _ncusps(hsys);
      return Houses(_cuspList(cusps, n), _list(ascmc, 10), ret < 0);
    });
  }

  /// As [housesArmc], also with the daily motions and the message of the
  /// library, as [housesEx2] (`swe_ctx_houses_armc_ex2`, manual 15.3).
  Houses housesArmcEx2(double armc, double geolat, double eps, String hsys, {double? sunDeclination}) {
    return using((a) {
      final cusps = _dbl(a), ascmc = _ascmcIn(a, hsys, sunDeclination), cs = _dbl(a), as = _dbl(a);
      final serr = _serr(a);
      final ret = c.swe_ctx_houses_armc_ex2(_p, armc, geolat, eps, hsys.codeUnitAt(0), cusps, ascmc, cs, as, serr);
      final n = _ncusps(hsys);
      return Houses(_cuspList(cusps, n), _list(ascmc, 10), ret < 0,
          cuspSpeed: _cuspList(cs, n), ascmcSpeed: _list(as, 10), warning: _text(serr));
    });
  }

  /// House position of a point with ecliptic longitude [lon] and latitude
  /// [lat] (`swe_ctx_house_pos`, manual 16.1): a value from 1.0 to
  /// 12.999999 that tells in which house the point is and how far from
  /// its cusp; for 'G' from 1.0 to 36.999999 (sectors numbered clockwise).
  /// [armc], [geolat], [eps] in degrees, as for [housesArmc]. For a
  /// mundane position in degrees: (position - 1) * 30.
  ///
  /// Throws [SweException] if the C function returns 0 (not computable):
  /// with Koch houses most often in polar regions, but also below the
  /// polar circle for circumpolar points with a high declination.
  double housePos(double armc, double geolat, double eps, String hsys, double lon, double lat) {
    return using((a) {
      final x = _dbl(a, [lon, lat]);
      final serr = _serr(a);
      final r = c.swe_ctx_house_pos(_p, armc, geolat, eps, hsys.codeUnitAt(0), x, serr);
      if (r == 0) throw SweException(-1, _text(serr) ?? 'house position not computable');
      return r;
    });
  }

  /// Gauquelin sector position (1.0 to 36.999999) of [body] or [star]
  /// (`swe_ctx_gauquelin_sector`, manual 16.1). [method]: 0 from the
  /// position with ecliptic latitude, 1 without latitude, 2 from rising
  /// and setting, 3 from rising and setting with refraction ([atpress] in
  /// hPa and [attemp] in degrees C are used only with 3). Throws
  /// [SweException], e.g. for a circumpolar body with method 2.
  double gauquelinSector(double jdUt, int body, int flags, int method, List<double> geopos,
      {String? star, double atpress = 0, double attemp = 0}) {
    return using((a) {
      final s = _starOrNull(a, star), g = _dbl(a, geopos);
      final d = a<Double>();
      d.value = 0;
      final serr = _serr(a);
      _check(c.swe_ctx_gauquelin_sector(_p, jdUt, body, s, flags, method, g, atpress, attemp, d, serr), serr);
      return d.value;
    });
  }
}
