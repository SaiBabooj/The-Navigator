# The Navigator — website

Landing page for The Navigator Android app: a single animated, scrolling page in the app's parchment/Dune aesthetic where visitors can download the APK.

## Non-negotiables

- **Download URL (stable, never change):** `https://github.com/SaiBabooj/The-Navigator/releases/latest/download/thenavigator-arm64.apk`
- **Release manifest (read at runtime for the latest version / notes):** `https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/update/latest.json`
  Shape: `{ "versionName", "versionCode", "apkUrl", "notes", "publishedAt" }`
- Do **not** edit `../app/`, `../update/`, or `../packages/` from website work — they are the Flutter app, release manifest, and a legacy-path mirror.
- The repository is public: no secrets, no service_role keys, no analytics keys checked in.

## Assets and design source

- `assets/brand/bird.png` — transparent compass-bird emblem (512px, keyed from the original).
- `assets/brand/bird-original.png` — original emblem on parchment (1858×1428).
- `assets/fonts/` — Bebas Neue (display), Rajdhani 300–700 (UI/body), Cinzel (antique accents). Same fonts the app ships.
- Colour tokens and look: `../app/packages/core_ui/lib/src/colors.dart` (`NavColors`) and `../app/packages/core_ui/lib/src/typography.dart`.
- Animations to echo from the app:
  - `../app/packages/core_ui/lib/src/widgets/dune_scene.dart` — parallax dune ridges, sun glow, wind streaks, dust motes.
  - `../app/packages/core_ui/lib/src/widgets/launch_curtain.dart` — cold-start reveal curtain.
  - `../app/packages/core_ui/lib/src/widgets/sandstorm.dart` — sandstorm sweep used for the in-app pull-to-refresh.
