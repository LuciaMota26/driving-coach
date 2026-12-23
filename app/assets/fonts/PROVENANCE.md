# Bundled Font Provenance

F002-T01 supplies the two unmodified upright variable font faces from Google Fonts
at revision `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9`. Both families are
licensed under the SIL Open Font License, Version 1.1. Each family directory
contains the upstream TTF and the complete, unmodified upstream `OFL.txt`
notice. No subsetting, modification, runtime font package, download or
machine-wide install is used.

## Bodoni Moda

- Source: `google/fonts` revision `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9`,
  directory `ofl/bodonimoda/`
- Upstream file: `BodoniModa[opsz,wght].ttf`
- Upstream URL:
  `https://github.com/google/fonts/blob/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/bodonimoda/BodoniModa%5Bopsz%2Cwght%5D.ttf`
- Local file: `assets/fonts/bodonimoda/BodoniModa[opsz,wght].ttf`
- Size: 162104 bytes
- SHA-256: `550f5e34ee0a828d7941b1fe9bc58b34e5260d3f33a61532e6d0a0114e79a5cf`
- Git blob SHA-1: `c5d582f8003ae692761dd8e9ce69de23cb9fea53`
- Licence: SIL Open Font License 1.1
- Notice: `assets/fonts/bodonimoda/OFL.txt`
  - Upstream file: `ofl/bodonimoda/OFL.txt`
  - Size: 4400 bytes
  - SHA-256: `931dfe2e0cd3c9443295f5c1d754b8a8403bf060df50c1d5900267ade83d0046`
  - Git blob SHA-1: `973cec73f0874f3b7821a44ff43e4a4c88e44844`
  - Copyright: Copyright 2020 The Bodoni Moda Project Authors
    (https://github.com/indestructible-type/Bodoni)

## Inter

- Source: `google/fonts` revision `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9`,
  directory `ofl/inter/`
- Upstream file: `Inter[opsz,wght].ttf`
- Upstream URL:
  `https://github.com/google/fonts/blob/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/inter/Inter%5Bopsz%2Cwght%5D.ttf`
- Local file: `assets/fonts/inter/Inter[opsz,wght].ttf`
- Size: 876576 bytes
- SHA-256: `29160a80ff49ddcab2c97711247e08b1fab27a484a329ce8b813d820dc559031`
- Git blob SHA-1: `047c92f6e2212473dc436020afed689527076d44`
- Licence: SIL Open Font License 1.1
- Notice: `assets/fonts/inter/OFL.txt`
  - Upstream file: `ofl/inter/OFL.txt`
  - Size: 4377 bytes
  - SHA-256: `5b9321a4298cfeb6b34354164a1c3afc3db114569984c502b9b35d988fd58c57`
  - Git blob SHA-1: `21f6aff961064c2e429f570995e446bcdd555422`
  - Copyright: Copyright 2020 The Inter Project Authors
    (https://github.com/rsms/inter)

## Registration and F002-T01 verification

- `app/pubspec.yaml` registers the single upright face for each family under
  Flutter `fonts` as `Bodoni Moda` and `Inter`, and registers both `OFL.txt`
  notices as explicit assets.
- The local files' Git blob SHA-1 values match the pinned upstream repository
  listing; their SHA-256 checksums are recorded above.
- `app/test/font_assets_test.dart` loads both TTF faces and both notices from
  the real Flutter asset bundle, checks the TTFs' sizes, `fvar` `opsz`/`wght`
  axes, upright `post` italic angle and the generated `FontManifest.json`
  registrations, and checks both OFL notices include their copyright and
  SIL OFL 1.1 text.
- The existing `assets/syllabus_catalog.json` registration is unchanged; its
  content and existing catalog tests are unaffected.
- Flutter 3.47.7 / Dart 3.13.5: `flutter analyze` reported no issues;
  `flutter test` full suite passed (53 tests, including the 5 new font asset
  tests); `flutter build bundle --release` bundled both TTFs and both OFL
  notices with matching SHA-256 checksums and registered both families in its
  `FontManifest.json`. Native glyph rendering, rendered weights and inspection
  of a built Windows distribution remain deferred to F002-T08.
