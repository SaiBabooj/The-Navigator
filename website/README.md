# The Navigator — website

Landing page for The Navigator Android app: a single animated, scrolling page in the app's parchment/Dune aesthetic where visitors can download the APK.

## Non-negotiables

- **Download URL (stable, never change):** `https://github.com/SaiBabooj/The-Navigator/releases/latest/download/Navigator.apk`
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
  - `../app/packages/core_ui/lib/src/widgets/sandstorm.dart` — sandstorm sweep used for the in-app pull-to-refresh.

## Files

- `index.html` — the whole page (semantic markup; static fallback text matches the current manifest).
- `styles.css` — all styling, design tokens, responsive rules, reduced-motion overrides.
- `main.js` — canvas Dune hero scene, sandstorm sweep, launch-curtain intro, procedural Dune soundscape (Web Audio ambient music + click/whoosh effects), manifest loader, pull-to-refresh, scroll reveal. No dependencies, no analytics, no audio files.
- `assets/` — self-hosted fonts and brand emblem. Nothing is loaded from third-party origins.
- `vercel.json` — cache + security headers for Vercel hosting.

## Preview locally

Static files, no build step:

```sh
cd website
python3 -m http.server 4173
# open http://127.0.0.1:4173
```

Or any static server (`npx serve website`). Open the page once with a fresh tab to see the intro curtain; it is shown once per browser session and is skippable with tap / key / scroll. Sandstorm sweep fires on any Download click, on the emblem/brand link, on "Refresh charts", and on a pull-down gesture at the top of the page on touch screens. With `prefers-reduced-motion: reduce`, particles, parallax, the sweep and the intro are all disabled.

Sound: the Dune ambient score is synthesised live with the Web Audio API and starts after the first click/tap/keypress, since browsers block audio before a gesture. It evolves instead of looping statically: D drone, wind, slow phrygian pad swells, ney-style lead phrases in D phrygian with legato glides (D Eb F G A Bb C D), a silent first cycle then a slow tribal frame-drum groove that swells in for three ~15.5s cycles and recedes (with a rim fill on the third), distant plucked bells and occasional oud-like arpeggio runs, soft sub pulse, and gentle stereo panning. Every click gets a soft parchment tick, primary actions get a thump, and the sandstorm sweep whooshes in time with the curtain. The speaker button in the nav mutes/unmutes everything; the choice is saved in `localStorage` (`nav_sound`).

## Deploy on Vercel

Live production: **https://the-navigator-woad.vercel.app** (project `the-navigator`, linked to this `website/` folder).

The site is fully static and needs no build step:

1. Vercel dashboard → **Add New → Project** → import `SaiBabooj/The-Navigator`.
2. Set **Root Directory** to `website`.
3. Framework Preset: **Other**. Leave Build Command and Output Directory empty (defaults). `website/vercel.json` is picked up from the root directory automatically.
4. Deploy. No environment variables are needed.

Or with the CLI from this folder: `npx vercel` (preview) and `npx vercel --prod`.

`cleanUrls` is on, so `/index.html` resolves to `/`. GitHub Pages also works as a fallback (serve the `website/` folder as-is) because all asset paths are relative.
