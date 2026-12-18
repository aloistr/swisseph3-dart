## House cusps

The cusps keep the numbering of the C library: `cusps[1]` is house 1 ..
`cusps[12]` house 12; `cusps[0]` is 0. The list has 13 elements, 37 for
the Gauquelin sectors 'G'. The same holds for the cusp speeds
([`EphemerisHouses.housesEx2`](../swisseph3/EphemerisHouses/housesEx2.html)). At polar latitudes, where a house system
cannot be computed, Porphyry houses are returned with
`porphyryFallback` set.

## Dates and times

[`julday`](../swisseph3/julday.html) takes the time in UT (Universal Time). For a clock time in a
time zone, convert it to UTC with [`utcTimeZone`](../swisseph3/utcTimeZone.html) and then to a Julian day
with [`EphemerisTime.utcToJd`](../swisseph3/EphemerisTime/utcToJd.html) (manual swephprg3 9.2). [`revjul`](../swisseph3/revjul.html) converts a
Julian day back to a date.

## Ephemeris files

The planets, the lunar nodes and apogee and the six built-in asteroids
for 1200 CE to 2400 CE are built into the library, as are copies of the
fixed star file `sefstars.txt` and of `seorbel.txt` (fictitious bodies).
For other dates or other asteroids, put the ephemeris files into a
directory and pass it: `Ephemeris(ephePath: '/path/to/ephe')`. A file in
this directory overrides the built-in data of the same name. If the
environment variable `SE_EPHE_PATH` is set, the C library uses it instead
(manual swephprg3 2.2).

## Thread safety

Every [`Ephemeris`](../swisseph3/Ephemeris-class.html) owns its own C context (`swe_ctx`, manual swephprg3
chapter 20) with its own settings, open files and caches. For parallel
work, every isolate creates its own [`Ephemeris`](../swisseph3/Ephemeris-class.html); no locks are needed. An
[`Ephemeris`](../swisseph3/Ephemeris-class.html) must not be used by two threads at the same time (manual
20.3). Call [`Ephemeris.dispose`](../swisseph3/Ephemeris/dispose.html) when done; otherwise a native finalizer
frees the context.

## Errors

Errors of the C library are thrown as [`SweException`](../swisseph3/SweException-class.html) with the code and
the message of the C library. Exceptions, as the manual describes them:
polar houses (above); [`EphemerisEclipses.riseTrans`](../swisseph3/EphemerisEclipses/riseTrans.html) returns `null` for a
circumpolar body; [`EphemerisHeliacal.visLimitMag`](../swisseph3/EphemerisHeliacal/visLimitMag.html) returns `retflag` -2
for a body below the horizon.
