## Unreleased

Documentation only, no change of the code:

- README, `example/example.dart` and the API documentation start with a
  chart (planets, houses), then the built-in asteroids; all other
  functions are grouped under "Other Functions".
- API documentation also on https://www.astro.com/swisseph/bindings/dart/
  (`tool/build-docs.sh`).

## 3.2.0

First version. Contains Swiss Ephemeris 3.02.00.

- Class `Ephemeris`: one context (`swe_ctx`) of the C library per object,
  thread-safe by design; all 79 context functions of the C library.
- The 28 functions without state (manual 20.2) as top-level functions.
- Constants with their C names (`SE_SUN`, `SEFLG_SPEED`, ...).
- The C library is compiled by a build hook; no Flutter needed.
