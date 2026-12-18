Six asteroids are built into the library, together with the planets; no
files are needed for them from 1200 CE to 2400 CE:

| Asteroid | Constant | Time range of the asteroid (manual swephprg3 2.1) |
|---|---|---|
| Chiron | `SE_CHIRON` | 675 CE to 4650 CE |
| Pholus | `SE_PHOLUS` | 2959 BCE to 7309 CE |
| Ceres | `SE_CERES` | 7801 BCE to 8400 CE |
| Pallas | `SE_PALLAS` | 7801 BCE to 8400 CE |
| Juno | `SE_JUNO` | 7801 BCE to 8400 CE |
| Vesta | `SE_VESTA` | 7801 BCE to 8400 CE |

Outside 1200 CE to 2400 CE the planetary files sepl*.se3 are needed.

```dart
final c = eph.calcUt(jd, SE_CHIRON, SEFLG_SWIEPH | SEFLG_SPEED);
```

All other asteroids need a file per asteroid in the ephemeris path. Which
files exist and where they go:

- general documentation swisseph3, 2.3 Asteroids, 2.3.1 Which asteroids
  are available:
  <https://www.astro.com/swisseph/swisseph3.htm#asteroids>
- programmer's manual swephprg3, 3.2.1 Additional asteroids:
  <https://www.astro.com/swisseph/swephprg3.htm#additional-asteroids-comets-interstellar-objects>
