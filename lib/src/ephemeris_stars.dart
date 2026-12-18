// Fixed stars (manual swephprg3 chapter 6).
part of 'ephemeris.dart';

/// Fixed star functions of [Ephemeris] (manual 6).
///
/// The stars of sefstars.txt are built into the library; a file
/// sefstars.txt in the ephemeris path has priority, so that users can
/// change star data or add their own stars.
///
/// [star] can be:
/// - a traditional name, compared without letter case and white space:
///   with the functions fixstar2* the complete name, or the beginning of
///   it followed by the wildcard '%' (e.g. "aldeb%"); the older functions
///   fixstar* treat every name as ending with a wildcard;
/// - a comma and a nomenclature name (Bayer or Flamsteed designation),
///   e.g. ",alTau"; letter case counts;
/// - a positive number: with fixstar2* the n-th star of a list sorted by
///   nomenclature names, with fixstar* the n-th star of the file.
///
/// The result has the full name found, traditional and nomenclature name
/// separated by a comma, e.g. "Aldebaran,alTau"; it can be used for the
/// next search. Errors (e.g. an unknown star) throw [SweException].
/// {@category Other Functions}
extension EphemerisStars on Ephemeris {
  // common part of the four position functions
  Star _fixstar(String star, double jd, int flags, int which) {
    return using((a) {
      final s = _star(a, star);
      final xx = _dbl(a);
      final serr = _serr(a);
      final ret = switch (which) {
        0 => c.swe_ctx_fixstar2_ut(_p, s, jd, flags, xx, serr),
        1 => c.swe_ctx_fixstar2(_p, s, jd, flags, xx, serr),
        2 => c.swe_ctx_fixstar_ut(_p, s, jd, flags, xx, serr),
        _ => c.swe_ctx_fixstar(_p, s, jd, flags, xx, serr),
      };
      final calc = _calcResult(ret, xx, serr);
      return Star(_text(s) ?? '', calc);
    });
  }

  /// Position of a fixed star for a Julian day in UT (`swe_ctx_fixstar2_ut`,
  /// manual 6.2). [flags] as for [Ephemeris.calcUt]; barycentric positions
  /// are not implemented. [Star.calc] has the position in the form of
  /// [Calc.xx].
  Star fixstar2Ut(String star, double jdUt, int flags) => _fixstar(star, jdUt, flags, 0);

  /// Position of a fixed star for a Julian day in TT (`swe_ctx_fixstar2`).
  Star fixstar2(String star, double jdEt, int flags) => _fixstar(star, jdEt, flags, 1);

  /// As [fixstar2Ut], older function with the other name search
  /// (`swe_ctx_fixstar_ut`, manual 6.2).
  Star fixstarUt(String star, double jdUt, int flags) => _fixstar(star, jdUt, flags, 2);

  /// As [fixstar2], older function with the other name search
  /// (`swe_ctx_fixstar`, manual 6.2).
  Star fixstar(String star, double jdEt, int flags) => _fixstar(star, jdEt, flags, 3);

  // common part of the two magnitude functions
  ({String name, double mag}) _mag(String star, bool v2) {
    return using((a) {
      final s = _star(a, star);
      final mag = a<Double>();
      mag.value = 0;
      final serr = _serr(a);
      final ret = v2 ? c.swe_ctx_fixstar2_mag(_p, s, mag, serr) : c.swe_ctx_fixstar_mag(_p, s, mag, serr);
      _check(ret, serr);
      return (name: _text(s) ?? '', mag: mag.value);
    });
  }

  /// Visual magnitude of a fixed star (`swe_ctx_fixstar2_mag`, manual
  /// 6.3): `name` the full name found, `mag` the magnitude. Strictly valid
  /// for the year 2000 only; variability and changes of distance are not
  /// taken into account.
  ({String name, double mag}) fixstar2Mag(String star) => _mag(star, true);

  /// As [fixstar2Mag], older function with the other name search
  /// (`swe_ctx_fixstar_mag`).
  ({String name, double mag}) fixstarMag(String star) => _mag(star, false);
}
