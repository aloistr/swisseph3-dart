/// Dart binding for the Swiss Ephemeris 3 C library (SE 3.02.00).
///
/// For a chart: create an [Ephemeris], compute the bodies with
/// [Ephemeris.calcUt] and the houses with [EphemerisHouses.houses]; take
/// the time from [julday] (UT). The planets, the lunar nodes and apogee,
/// Chiron, Pholus, Ceres, Pallas, Juno and Vesta for 1200 CE to 2400 CE
/// are built into the library; no ephemeris files are needed for them.
///
/// Thread-safe by design: every [Ephemeris] owns its own C context
/// (`swe_ctx`, manual swephprg3 chapter 20). The classic stateful swe_X()
/// functions are not offered; only the functions without state (manual
/// 20.2) are plain functions.
library;

export 'src/constants.g.dart';
export 'src/ephemeris.dart';
