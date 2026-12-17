/// Dart binding for the Swiss Ephemeris 3 C library (SE 3.02.00).
///
/// Thread-safe by design: every [Ephemeris] owns its own C context
/// (`swe_ctx`, manual swephprg3 chapter 20). The classic stateful swe_X()
/// functions are not offered; only the functions without state (manual
/// 20.2) are plain functions.
library;

export 'src/constants.g.dart';
export 'src/ephemeris.dart';
