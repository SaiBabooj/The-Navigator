# The Navigator

Companion app for bikers and road travellers — plan the ride, lead a group on a shared map, join by QR, and reach nearby riders. Built with a parchment-map aesthetic and glance-readable typography.

## Repository layout

```
.
├── app/                      # Flutter app monorepo (Dart pub workspace)
│   ├── apps/app/             # navigator_app — main Flutter app
│   ├── packages/             # core_ui, core_services, feature_* modules
│   ├── supabase/             # SQL migrations for the Supabase project
│   ├── tool/build_release.sh # signed release APK builder
│   └── pubspec.yaml          # workspace root
├── website/                  # landing page (separate build; see website/README.md)
├── update/latest.json        # release manifest fetched by shipped apps
├── packages/feature_map/assets/map/parchment_style.json  # legacy URL mirror for v0.2.0 installs
└── .github/workflows/ci.yaml
```

Paths below are written relative to `app/` unless they start with `app/`, `website/` or `update/`.

## Modules

| Module | Package | Responsibility | Phase |
|---|---|---|---|
| Map | `packages/feature_map` | Trip planning, routing, offline map regions | 1 |
| Navigator | `packages/feature_navigator` | Ride rooms, shared minimal map HUD, host admin, offline convoy tracking | 2 / 5 |
| QR Space | `packages/feature_qrspace` | Join a room via QR scan, code entry, deep links | 3 |
| Request | `packages/feature_request` | Visibility-based nearby rider discovery, messaging, voicemail | 4 |

Shared packages (all under `app/`):

- `packages/core_ui` — parchment design system (palette, typography, widgets)
- `packages/core_services` — shared services (preferences now; location/connectivity/storage in later phases)
- `apps/app` — the Flutter application shell

Each feature module is fully independent (own package, own pubspec) so future development happens in parallel without coupling.

## Tech stack

- **Client:** Flutter (Dart), Android first, iOS later
- **State:** Riverpod · **Navigation:** go_router
- **Maps:** MapLibre with offline regions, OSM vector tiles (Phase 1)
- **Backend:** Supabase — Postgres, Auth, Realtime, Storage (Phase 2+)
- **Monorepo:** Dart pub workspaces + Melos
- **Fonts:** Bebas Neue (display), Rajdhani (UI), Cinzel (antique accents) — all SIL OFL

## Build plan

- [x] **Phase 0 — Foundation:** monorepo, CI, design system, app shell (Home hub + Map / Ride / Scan / Riders tabs), onboarding/permissions primer
- [x] **Phase 1 — Map module:** MapLibre parchment map, place search, trip planning, saved trips, offline region download
- [x] **Phase 2 — Navigator module:** auth, room create/join, realtime rider markers, minimal map HUD
- [x] **Phase 3 — QR Space:** QR generation + scanning + deep links
- [ ] **Phase 4 — Request module:** opt-in visibility, nearby discovery, request/accept, chat + voicemail, safety controls
- [ ] **Phase 5 — Offline resilience:** precomputed offline turn-by-turn, queued pings, BLE convoy presence proof of concept
- [ ] **Phase 6 — Hardening & release:** startup performance, Play Store compliance, Android release, iOS port

## Map module (Phase 1)

- **Map canvas:** MapLibre GL with the parchment style (`packages/feature_map/assets/map/parchment_style.json`), rendered from OpenFreeMap vector tiles.
- **Place search:** OpenStreetMap Nominatim (debounced), results added as trip stops.
- **Trip planning:** stops are routed with the OSRM demo server; the route stores geometry plus precomputed turn-by-turn steps for later offline navigation.
- **Saved trips:** stored on device with Drift (SQLite); load a saved trip back onto the map.
- **Offline maps:** frame an area on screen and download it as a MapLibre offline region. MapLibre needs the style by URL, so `kParchmentStyleUrl` points at the bundled `parchment_style.json` in this public repo (`app/packages/feature_map/assets/map/`, `main` branch) — push asset changes before testing downloads. `packages/feature_map/assets/map/parchment_style.json` at the repository root is a frozen mirror kept only so v0.2.0 installs (which request the old path) keep working; it can be removed once everyone is on a newer release.
- Android builds need **JDK 21** (MapLibre Android SDK requirement); set `JAVA_HOME` to a JDK 21 install before building.

## Navigator module (Phase 2)

- **Ride rooms:** anonymous Supabase auth; the host names the room and shares its 6-character code, riders join with the code. Host ends the ride; riders leave.
- **Realtime:** Postgres changes on `rooms`, `room_members` and `rider_locations` stream the roster and live positions to every member. Tables and row-level security come from `supabase/migrations/0001_phase2_ride_rooms.sql`.
- **Minimal map HUD:** MapLibre parchment canvas with rider markers (rust = you, forest = host, sepia = other riders), room code chip (tap to copy), rider count, roster with distance to you, GPS banner, and host End / rider Leave controls.
- **Location:** `geolocator` position stream (high accuracy, 8 m filter), throttled to one publish every 2 s while in a room.
- **Supabase setup (one-time, per project):**
  1. Authentication → Sign In / Providers → **Anonymous sign-ins → ON**
  2. SQL Editor → New query → paste and run `supabase/migrations/0001_phase2_ride_rooms.sql`
- Project URL and publishable key sit in `apps/app/lib/src/supabase_config.dart`; override per build with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Only the publishable client key belongs in the app — never the service_role key.

## QR Space module (Phase 3)

- **Invite links:** every room code maps to `thenavigator://join/<CODE>` (`roomJoinLink` / `parseRideCode` in `packages/feature_qrspace/lib/src/qr_links.dart`). Web links ending `/join/<CODE>` (including `https://thenavigator.app/join/<CODE>`) are also understood.
- **QR generation:** while hosting, the live Navigator HUD shows a QR button that opens `RoomQrCard` — a parchment bottom sheet with the ride QR (rendered by `qr_flutter`), the room code, and Copy invite link / Copy code buttons. `feature_navigator` stays decoupled via `roomQrBuilderProvider`, which the app overrides with `RoomQrCard`.
- **QR scanning:** QR Space offers "Open scanner", which launches `mobile_scanner` (bundled ML Kit barcode scanning, CAMERA permission requested at runtime). Non-Navigator QR payloads are rejected with an inline notice; `CAMERA` permission is declared in `apps/app/android/app/src/main/AndroidManifest.xml`.
- **Manual entry:** the same page accepts a typed 6-character room code as a fallback.
- **Join flow:** scanned codes, typed codes and deep links all land on `/join/:code` (`JoinPage`), which shows the invite, lets the rider confirm their name, handles "already in this ride" / "in another ride" conflicts, and drops them onto the live HUD.
- **Deep links:** Android intent-filter for scheme `thenavigator`, host `join`. GoRouter ignores the host of custom-scheme URIs, so the router's top-level `redirect` (`rideInviteRedirect`) maps `thenavigator://join/<CODE>` to `/join/<CODE>`.

## App shell, Home & Dune UI

- **Home hub (`/home`):** the first screen after onboarding. A living dune horizon frames the rider greeting, a live-ride card when you're in a room (room name, code, rider count, return shortcut), four quick actions (Lead a ride, Join a ride, Plan a route, Nearby riders), and a local logbook of recent rides. Pull to refresh sweeps a sandstorm across the screen and refreshes the logbook.
- **Tab order by rider intent:** Home → Map → Ride (Navigator rooms) → Scan (QR Space) → Riders (Phase 4 placeholder). The Start page and onboarding walkthrough mirror the same five surfaces.
- **Dune visual language:** warmer parchment, leather ink, spice/ember accents and dune-sun highlights. `NavColors` in `packages/core_ui/lib/src/colors.dart` carries the palette (including new `duneSun`, `spice`, `ember`, `leather`, `night` tokens).
- **Ambient FX (core_ui):** `DuneScene` paints parallax dune ridges, sky gradient, sun glow, wind streaks and dust motes; `SandstormLayer` sweeps a dust curtain on key moments (finishing onboarding, pull-to-refresh). `NavFxScope` (backed by `navFxProvider`) lets Settings switch sand effects between Full / Subtle / Off and toggle sandstorms. Ambient loops stop entirely when sand is Off.
- **Launch:** cold starts show only the native Android compass-bird splash screen until the first Flutter frame. No in-app launch animation.
- **Settings (`/settings`):** opened from the gear on Home. Controls graphics & motion and sound & music, shows real runtime permission status for Location and Camera via the `thenavigator/system` MethodChannel (`MainActivity.kt`) with Allow / system settings actions, lists and clears ride history (tapping an entry reopens its invite), edits the saved rider name, and replays the welcome tour.
- **Ride history:** `AppPreferences` stores the last 20 hosted/joined rooms (`ride_history_v1`) as encoded `RideHistoryEntry` records. `RideSessionController` writes a started entry when entering a room and stamps `endedAt` on leave, end-room, or host-ended notice — so Home and Settings show real rides rather than mock data.
- **Tests:** the widget tests disable sand FX through mocked preferences so `pumpAndSettle` stays finite; FX-specific sandstorm tests opt back in.

## Sound & music

- **Ambient score:** two looping Dune-inspired tracks — `Dune Drift` (slow wind, warm drone and a quiet heartbeat) and `Caravan Dusk` (a soft hand-drum pulse under the stars) — bundled as MP3s in `apps/app/assets/audio/music/` (~48 s seamless loops, ~580 KB each). `AudioController` (`apps/app/lib/src/audio/audio_controller.dart`) starts the saved track at launch with a soft fade-in, follows the rider's settings, and pauses in the background / resumes on return.
- **UI sounds:** a gentle parchment tap on `PressScale` buttons and dialogs (stationary short presses only — scroll drags stay silent) and a soft sandstorm whoosh alongside the existing sandstorm transition. `NavSoundScope` / `playNavCue` in `core_ui/lib/src/sound.dart` let shared widgets emit `NavCue.tap` / `NavCue.sandstorm` without depending on an audio plugin; the app root wires the scope to `AudioController.playCue`.
- **Assets:** `apps/app/assets/audio/sfx/tap.wav` and `sandstorm.mp3`, synthesised procedurally and kept tiny (~25 KB combined). Playback uses `audioplayers`, with `PlayerMode.lowLatency` for the tap.
- **Settings (`/settings` → Sound & music):** Music on/off, ambient track picker, music volume, Sounds on/off, and sound effects volume. Defaults are quiet (music 45%, effects 60%) and every choice persists in `AppPreferences` (`audio_music_enabled_v1`, `audio_track_v1`, `audio_music_volume_v1`, `audio_sounds_enabled_v1`, `audio_sfx_volume_v1`).
- **Tests:** unit and widget tests in `apps/app/test/audio_controller_test.dart` use a fake `AudioBackend`; shell and update tests override `audioBackendProvider` with a silent backend.

## Development

```bash
# one-time (workspace root is app/)
cd app
flutter pub get   # resolves the whole workspace

# quality gates
dart analyze
flutter test apps/app packages/feature_map packages/feature_navigator packages/feature_qrspace

# regenerate Drift code after changing the database schema
cd packages/feature_map && dart run build_runner build

# run the app (connect an Android device or start an emulator first)
cd apps/app && flutter run
```

## Release & in-app updates

- **Release build:** `tool/build_release.sh` (run from `app/`, needs JDK 21 and the gitignored `apps/app/android/key.properties` + `upload-keystore.jks`) → `apps/app/build/release/Navigator.apk`. Version comes from `apps/app/pubspec.yaml` and is baked into the app as `APP_VERSION_NAME` / `APP_VERSION_CODE`.
- **Publish:** create a GitHub Release tagged `vX.Y.Z` with asset name `Navigator.apk` (`gh release create vX.Y.Z apps/app/build/release/Navigator.apk --target main --latest`).
- **Update check:** shipped apps fetch `update/latest.json` from `main` after launch; if its `versionCode` is newer than the installed build they offer the update, download the APK via Android DownloadManager and open the package installer. Bump `version` in `apps/app/pubspec.yaml` **and** `update/latest.json` together for every release.
- **Signing key:** keep `upload-keystore.jks` / `key.properties` out of git (public repo) and backed up — every future update must be signed with the same key.

## Website

`website/` holds the landing page (download button + visuals) — see `website/README.md` for the URL and design contract.

## Design language

Sun-bleached parchment (`#EAD2A0` / `#F7EACB`), sepia ink (`#3C2A18`), ochre (`#C99C50`), rust/spice (`#B2491F` / `#C25A24`), dune sun (`#FFD58A`), ember (`#E39A4B`), leather (`#241910`), forest (`#4E6B3C`) — an antique chart warmed by a desert sunset, with compass-rose line art, ornamental frames and drifting dune/sand motion. Typography is sized for glance-readability at speed.

## Font licenses

Bebas Neue, Rajdhani, and Cinzel are distributed under the SIL Open Font License (see each family's license in Google Fonts).
