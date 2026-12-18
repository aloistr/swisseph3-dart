// Safe API: class Ephemeris owns one C context (swe_ctx), plus the
// functions without state (manual swephprg3 20.2).
//
// The context functions are grouped like the manual, one part file each,
// as extensions of Ephemeris (they are exported with this library):
//   ephemeris_stars.dart      fixed stars (manual 6)
//   ephemeris_crossings.dart  crossings (manual 4)
//   ephemeris_orbits.dart     nodes, apsides, orbital elements (manual 7)
//   ephemeris_eclipses.dart   eclipses, occultations, phenomena, azalt,
//                             risings and settings (manual 8)
//   ephemeris_heliacal.dart   heliacal events (manual 8.17-8.19)
//   ephemeris_time.dart       UTC, time equation, Delta T, ayanamsa, sidereal
//                             time (manual 9, 10, 12, 17)
//   ephemeris_houses.dart     houses, house position (manual 15, 16)
//   stateless.dart            the 28 functions without state (manual 20.2)
// Every double array handed to C has _pad elements; the result lists have
// the length the manual documents.
library;

import 'dart:convert';
import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'bindings.g.dart' as c;
import 'constants.g.dart';

part 'ephemeris_stars.dart';
part 'ephemeris_crossings.dart';
part 'ephemeris_orbits.dart';
part 'ephemeris_eclipses.dart';
part 'ephemeris_heliacal.dart';
part 'ephemeris_time.dart';
part 'ephemeris_houses.dart';
part 'stateless.dart';

/// Size of the C error and name buffers: AS_MAXCH (sweodef.h:152).
const int _asMaxch = 256;

/// Size of the star name buffer: twice SE_MAX_STNAME (swephexp.h:300).
const int _starLen = 2 * SE_MAX_STNAME;

/// Every double array handed to C has this many elements, more than the
/// largest size the manual asks for (50), as a guard against overruns.
const int _pad = 100;

/// Error of the C library, or of an argument the C library would not
/// handle correctly.
/// {@category More}
class SweException implements Exception {
  /// Negative return code of the C function (usually -1, ERR).
  final int code;

  /// Error text of the C library (its serr), or of this package.
  final String message;
  SweException(this.code, this.message);
  @override
  String toString() => 'SweException($code): $message';
}

/// Result of [Ephemeris.calc], [Ephemeris.calcUt], [Ephemeris.calcPctr]
/// and the fixed star functions.
/// {@category Calculating a Chart}
class Calc {
  /// Position and speed, 6 doubles (manual 3.4):
  /// - ecliptic (default): `[0]` longitude, `[1]` latitude in degrees, `[2]`
  ///   distance in AU, `[3]` speed in longitude, `[4]` speed in latitude in
  ///   degrees/day, `[5]` speed in distance in AU/day;
  /// - with SEFLG_EQUATORIAL: right ascension and declination instead of
  ///   longitude and latitude, and their speeds;
  /// - with SEFLG_XYZ: rectangular coordinates x, y, z in AU and their
  ///   speeds dx, dy, dz;
  /// - with SEFLG_RADIANS: angles in radians instead of degrees.
  ///
  /// The speeds are computed only with SEFLG_SPEED (manual 3.3.3).
  final List<double> xx;

  /// The flags the library actually used (manual 3.5). Usually the flags
  /// given; the library removes incompatible flags (e.g. SEFLG_TOPOCTR
  /// with SEFLG_HELCTR) and adds some (SEFLG_SWIEPH if no ephemeris flag
  /// was given; SEFLG_NONUT with SEFLG_J2000 or SEFLG_SIDEREAL;
  /// SEFLG_NOABERR and SEFLG_NOGDEFL with SEFLG_HELCTR or SEFLG_BARYCTR).
  final int retflag;

  /// Warning text of the library, null if none.
  final String? warning;
  Calc(this.xx, this.retflag, this.warning);
}

/// Result of the fixed star functions.
/// {@category Other Functions}
class Star {
  /// Full name of the star found: traditional and nomenclature name,
  /// separated by a comma, e.g. "Aldebaran,alTau" (manual 6.2).
  final String name;

  /// Position of the star.
  final Calc calc;
  Star(this.name, this.calc);
}

// --- helpers for the C calls (library-private) ---

// text of a C char buffer; null if NULL or empty
String? _text(Pointer<Char> p) {
  if (p == nullptr) return null;
  final s = p.cast<Utf8>().toDartString();
  return s.isEmpty ? null : s;
}

// error buffer of AS_MAXCH chars, initialized empty
Pointer<Char> _serr(Arena a) {
  final p = a<Char>(_asMaxch);
  p[0] = 0;
  return p;
}

// double array of _pad elements, zeroed, with [init] copied to its start
Pointer<Double> _dbl(Arena a, [List<double>? init]) {
  final p = a<Double>(_pad);
  final l = p.asTypedList(_pad);
  l.fillRange(0, _pad, 0.0);
  if (init != null) {
    if (init.length > _pad) throw ArgumentError('array too long: ${init.length}');
    l.setAll(0, init);
  }
  return p;
}

// first n elements of a C double array as a Dart list
List<double> _list(Pointer<Double> p, int n) => List.of(p.asTypedList(n));

// writable star (or object) name buffer of 2 * SE_MAX_STNAME chars: the C
// functions write the full name back into it
Pointer<Char> _star(Arena a, String star) {
  final bytes = star.toNativeUtf8(allocator: a);
  if (bytes.length >= _starLen ~/ 2) throw SweException(-1, 'star name too long');
  final p = a<Char>(_starLen + 1);
  p.cast<Uint8>().asTypedList(_starLen + 1).fillRange(0, _starLen + 1, 0);
  p.cast<Uint8>().asTypedList(bytes.length).setAll(0, bytes.cast<Uint8>().asTypedList(bytes.length));
  return p;
}

// optional star name: NULL if null or empty (the C functions then use ipl)
Pointer<Char> _starOrNull(Arena a, String? star) =>
    (star == null || star.isEmpty) ? nullptr : _star(a, star);

// throws for a negative C return code, with the text of serr
void _check(int ret, Pointer<Char> serr) {
  if (ret < 0) throw SweException(ret, _text(serr) ?? '');
}

// Calc from a return code, xx and serr (after _check)
Calc _calcResult(int ret, Pointer<Double> xx, Pointer<Char> serr) {
  _check(ret, serr);
  return Calc(_list(xx, 6), ret, _text(serr));
}

/// One independent state of the Swiss Ephemeris (C `swe_ctx`, manual
/// swephprg3 chapter 20).
///
/// The settings, open files and caches of one object never change the
/// results of another. An object belongs to the isolate that created it;
/// for parallel work every isolate creates its own Ephemeris. The context
/// is freed by [dispose], or by a native finalizer (`swe_ctx_free`) when
/// the object becomes unreachable.
///
/// More methods are in the extensions of this library (stars, crossings,
/// orbits, eclipses, heliacal, time, houses).
/// {@category Calculating a Chart}
class Ephemeris implements Finalizable {
  static final _finalizer = NativeFinalizer(
      Native.addressOf<NativeFunction<Void Function(Pointer<c.swe_ctx>)>>(c.swe_ctx_free).cast());
  Pointer<c.swe_ctx> _ctx;

  Ephemeris._(this._ctx);

  /// Creates a context (`swe_ctx_new`) with default settings and sets the
  /// ephemeris path (manual 20.1: set the path first): [ephePath], a
  /// directory or a list of directories, or the default path of the C
  /// library if null. If the environment variable SE_EPHE_PATH is set, the
  /// C library uses it instead (manual 2.2).
  factory Ephemeris({String? ephePath}) {
    final ctx = c.swe_ctx_new();
    if (ctx == nullptr) {
      throw SweException(-1, 'swe_ctx_new failed (out of memory)');
    }
    final e = Ephemeris._(ctx);
    _finalizer.attach(e, ctx.cast(), detach: e);
    e.setEphePath(ephePath);
    return e;
  }

  Pointer<c.swe_ctx> get _p {
    if (_ctx == nullptr) throw StateError('Ephemeris is disposed');
    return _ctx;
  }

  /// Frees the context now (`swe_ctx_free`); the object is unusable after.
  void dispose() {
    if (_ctx == nullptr) return;
    _finalizer.detach(this);
    c.swe_ctx_free(_ctx);
    _ctx = nullptr;
  }

  /// Closes the files of the context and frees its caches (`swe_ctx_close`);
  /// the context stays usable. As manual 20.1 asks, the ephemeris path is
  /// set again (the default; pass [ephePath] for another directory).
  void close({String? ephePath}) {
    c.swe_ctx_close(_p);
    setEphePath(ephePath);
  }

  // --- settings (manual 2, 10, 11, 12) ---

  /// Directory (or list of directories) of the ephemeris files
  /// (`swe_ctx_set_ephe_path`); null = the default path. Throws
  /// [SweException] if the path is longer than the C library accepts: it
  /// would silently use the default path instead (sweph.c
  /// swi_choose_ephe_path(): at most AS_MAXCH - 1 - 13 = 242 bytes).
  void setEphePath(String? path) {
    if (path != null) {
      final len = utf8.encode(path).length;
      if (len > _asMaxch - 1 - 13) {
        throw SweException(-1, 'ephemeris path has $len bytes, the C library accepts ${_asMaxch - 1 - 13}');
      }
    }
    using((a) {
      final p = path == null ? nullptr : path.toNativeUtf8(allocator: a).cast<Char>();
      c.swe_ctx_set_ephe_path(_p, p);
    });
  }

  /// Name of the JPL ephemeris file for SEFLG_JPLEPH (`swe_ctx_set_jpl_file`).
  void setJplFile(String fname) {
    using((a) => c.swe_ctx_set_jpl_file(_p, fname.toNativeUtf8(allocator: a).cast()));
  }

  /// Observer position for SEFLG_TOPOCTR (`swe_ctx_set_topo`): geographic
  /// longitude and latitude in degrees (east and north positive, manual
  /// 14), altitude above sea level in m.
  void setTopo(double geolon, double geolat, double geoalt) {
    c.swe_ctx_set_topo(_p, geolon, geolat, geoalt);
  }

  /// Sidereal mode for SEFLG_SIDEREAL (`swe_ctx_set_sid_mode`, manual
  /// 12.1): [sidMode] SE_SIDM_FAGAN_BRADLEY (the default), SE_SIDM_LAHIRI
  /// etc. [t0] (Julian day) and [ayanT0] (ayanamsa at t0 in degrees) are
  /// used only with SE_SIDM_USER.
  void setSidMode(int sidMode, {double t0 = 0, double ayanT0 = 0}) {
    c.swe_ctx_set_sid_mode(_p, sidMode, t0, ayanT0);
  }

  /// Models of precession, nutation, Delta T etc. (`swe_ctx_set_astro_models`),
  /// e.g. "SE3.00" (swephlib.c 4567-4580) or a list of model numbers as
  /// given by [getAstroModels].
  void setAstroModels(String samod, int flags) {
    using((a) => c.swe_ctx_set_astro_models(_p, samod.toNativeUtf8(allocator: a).cast(), flags));
  }

  /// Description of the astronomical models in use
  /// (`swe_ctx_get_astro_models` with samod NULL; swephlib.c: "for inhouse
  /// testing only"). Several lines of text.
  String getAstroModels(int flags) {
    return using((a) {
      // sdet gets about 10 lines of at most AS_MAXCH chars (swephlib.c 4805-4885)
      final sdet = a<Char>(16 * _asMaxch);
      sdet[0] = 0;
      c.swe_ctx_get_astro_models(_p, nullptr, sdet, flags);
      return _text(sdet) ?? '';
    });
  }

  /// Switches the interpolation of nutation on or off
  /// (`swe_ctx_set_interpolate_nut`; not described in the manual).
  void setInterpolateNut(bool doInterpolate) {
    c.swe_ctx_set_interpolate_nut(_p, doInterpolate ? 1 : 0);
  }

  /// Number of the JPL ephemeris the Swiss Ephemeris files were derived
  /// from, e.g. 441 (`swe_ctx_get_denum`).
  int getDenum() => c.swe_ctx_get_denum(_p);

  /// Ephemeris file used by the last calculation
  /// (`swe_ctx_get_current_file_data`, manual 2.7). [ifno]: 0 planet file
  /// (sepl_xxx) or JPL file, 3 asteroid or planetary moon file, 4 star
  /// file. Null if there is no data.
  ///
  /// `path`: full path of the file. For ifno 0, the built-in ephemeris
  /// (1200 CE to 2400 CE) is given as the bare file name, e.g.
  /// "sepl_18.se3", a file on disk with its directory. `start`, `end`:
  /// time range of the file (Julian days); `denum`: number of the JPL
  /// ephemeris the file was derived from. The three are 0 for a JPL file
  /// or a star file.
  ({String path, double start, double end, int denum})? getCurrentFileData(int ifno) {
    return using((a) {
      final ts = a<Double>(), te = a<Double>();
      final dn = a<Int>();
      ts.value = 0;
      te.value = 0;
      dn.value = 0;
      final p = c.swe_ctx_get_current_file_data(_p, ifno, ts, te, dn);
      final s = _text(p);
      if (s == null) return null;
      return (path: s, start: ts.value, end: te.value, denum: dn.value);
    });
  }

  // --- positions (manual 3) ---

  // common part of calc and calcUt
  Calc _calc(double jd, int body, int flags, bool ut) {
    return using((a) {
      final xx = _dbl(a);
      final serr = _serr(a);
      final ret = ut
          ? c.swe_ctx_calc_ut(_p, jd, body, flags, xx, serr)
          : c.swe_ctx_calc(_p, jd, body, flags, xx, serr);
      return _calcResult(ret, xx, serr);
    });
  }

  /// Position of a body for a Julian day in UT (`swe_ctx_calc_ut`, manual
  /// 3). [body]: SE_SUN, SE_MOON, ... SE_PLUTO, SE_MEAN_NODE, SE_TRUE_NODE,
  /// SE_CHIRON, SE_AST_OFFSET + asteroid number etc. (manual 3.2).
  /// [flags]: an ephemeris flag (SEFLG_SWIEPH, SEFLG_JPLEPH) combined with
  /// option bits such as SEFLG_SPEED, SEFLG_EQUATORIAL, SEFLG_HELCTR,
  /// SEFLG_TOPOCTR (after [setTopo]), SEFLG_SIDEREAL (after [setSidMode])
  /// (manual 3.3). Throws [SweException] on an error, e.g. a missing
  /// ephemeris file or a date outside the ephemeris (manual 3.5).
  Calc calcUt(double jdUt, int body, int flags) => _calc(jdUt, body, flags, true);

  /// As [calcUt] for a Julian day in TT (`swe_ctx_calc`).
  Calc calc(double jdEt, int body, int flags) => _calc(jdEt, body, flags, false);

  /// Position of [body] seen from the body [center] instead of the Earth
  /// (`swe_ctx_calc_pctr`, manual 3); [jdEt] in TT, [flags] as for
  /// [calcUt].
  Calc calcPctr(double jdEt, int body, int center, int flags) {
    return using((a) {
      final xx = _dbl(a);
      final serr = _serr(a);
      return _calcResult(c.swe_ctx_calc_pctr(_p, jdEt, body, center, flags, xx, serr), xx, serr);
    });
  }

  /// Name of a body, e.g. SE_MARS -> "Mars" (`swe_ctx_get_planet_name`,
  /// manual 18.6.3).
  String getPlanetName(int body) {
    return using((a) {
      final buf = a<Char>(_asMaxch);
      buf[0] = 0;
      c.swe_ctx_get_planet_name(_p, body, buf);
      return _text(buf) ?? '';
    });
  }
}
