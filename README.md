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
- [ ] **Phase 1 — Map module:** MapLibre, place search, trip planning, offline region download
- [ ] **Phase 2 — Navigator module:** auth, room create/join, realtime rider markers, minimal map HUD
- [ ] **Phase 3 — QR Space:** QR generation + scanning + deep links
- [ ] **Phase 4 — Request module:** opt-in visibility, nearby discovery, request/accept, chat + voicemail, safety controls
- [ ] **Phase 5 — Offline resilience:** precomputed offline turn-by-turn, queued pings, BLE convoy presence proof of concept
- [ ] **Phase 6 — Hardening & release:** startup performance, Play Store compliance, Android release, iOS port

## Development

```bash
# one-time
flutter pub get   # from repo root — resolves the whole workspace

# quality gates
dart analyze
flutter test apps/app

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
