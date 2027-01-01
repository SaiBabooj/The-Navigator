# The Navigator

Companion app for bikers and road travellers — plan the ride, lead a group on a shared map, join by QR, and reach nearby riders. Built with a parchment-map aesthetic and glance-readable typography.

## Modules

| Module | Package | Responsibility | Phase |
|---|---|---|---|
| Map | `packages/feature_map` | Trip planning, routing, offline map regions | 1 |
| Navigator | `packages/feature_navigator` | Ride rooms, shared minimal map HUD, host admin, offline convoy tracking | 2 / 5 |
| QR Space | `packages/feature_qrspace` | Join a room via QR scan, code entry, deep links | 3 |
| Request | `packages/feature_request` | Visibility-based nearby rider discovery, messaging, voicemail | 4 |

Shared packages:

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

- [x] **Phase 0 — Foundation:** monorepo, CI, design system, app shell with 4 module tabs, onboarding/permissions primer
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
- **Offline maps:** frame an area on screen and download it as a MapLibre offline region. MapLibre needs the style by URL, so `kParchmentStyleUrl` points at the bundled `parchment_style.json` in this public repo (`main` branch) — push asset changes before testing downloads. Stored areas can be reviewed by size and deleted.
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

## Development

```bash
# one-time
flutter pub get   # from repo root — resolves the whole workspace

# quality gates
dart analyze
flutter test apps/app packages/feature_map packages/feature_navigator packages/feature_qrspace

# regenerate Drift code after changing the database schema
cd packages/feature_map && dart run build_runner build

# run the app (connect an Android device or start an emulator first)
cd apps/app && flutter run
```

## Structure

```
.
├── apps/
│   └── app/                  # navigator_app — main Flutter app
├── packages/
│   ├── core_ui/              # design system (theme, fonts, widgets)
│   ├── core_services/        # shared services
│   ├── feature_map/
│   ├── feature_navigator/
│   ├── feature_qrspace/
│   └── feature_request/
├── .github/workflows/ci.yaml
└── pubspec.yaml              # workspace root
```

## Design language

Aged parchment (`#E8D5A9`), sepia ink (`#4A3620`), ochre (`#B89B5E`), rust (`#A0452E`), forest (`#4F6F3E`) — antique cartography with compass-rose line art and ornamental frames. Typography is sized for glance-readability at speed.

## Font licenses

Bebas Neue, Rajdhani, and Cinzel are distributed under the SIL Open Font License (see each family's license in Google Fonts).
