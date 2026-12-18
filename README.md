# zalazer-files — public file shelf of Zalazer

One **latest** version of each released game lives here. Downloads come from releases.
A game's link never changes: only the version, the hash and the date in the table do.

## Shelf rules

- one release per game, permanent tag `<game>-latest`, title "<game> - latest";
- fixed file names without a version number: `<game>.apk`, `<game>-win-x64.zip`, `<game>-linux-x64.zip`;
- on update the old assets are removed, the new ones are uploaded, the table is updated;
- only the latest version lives here; every earlier version stays in the private repository of the game;
- the sha256 in the table always equals the hash of the asset in the release.

## Games

| Game | Version | File | Size | sha256 | Date |
| --- | --- | --- | --- | --- | --- |
| ZaGlobe | 1.29 (code 38) | zaglobe.apk | 7 520 630 B (7.2 MiB) | 8d580e1a8d433f59ba6eb7dc700a13d54cb9927f1d92d241bcbb9d3370de3266 | 2026-12-19 |
| ZaGlobe | 1.29 (code 38) | zaglobe-win-x64.zip | 160 040 515 B (152.6 MiB) | 5ca35527922bf4da0aae634a5da43a2b38249340cffead716f5ac2bae9077d02 | 2026-12-19 |
| ZaGlobe | 1.29 (code 38) | zaglobe-linux-x64.zip | 125 316 361 B (119.5 MiB) | 59b8b06f06a673adf4dd41b45142b1e2bdb1bfd6902fd55e38b0caa8690feeb6 | 2026-12-19 |

CarChase is unreleased and has no packages here: it was withdrawn on 2026-12-19. The closed
archive of CarChase lives in `Zalazer/carchaseodesa`.

## Permanent links

- ZaGlobe, Android: https://github.com/Zalazer/zalazer-files/releases/download/zaglobe-latest/zaglobe.apk
- ZaGlobe, Windows x64: https://github.com/Zalazer/zalazer-files/releases/download/zaglobe-latest/zaglobe-win-x64.zip
- ZaGlobe, Linux x64: https://github.com/Zalazer/zalazer-files/releases/download/zaglobe-latest/zaglobe-linux-x64.zip

## How to verify a file

```
sha256sum zaglobe.apk
```

The hash must match the table and the hash in the release description.
