/// Bundled copy of the parchment style for the live canvas (works offline).
/// Flutter registers package assets under `packages/<package>/`, which is the
/// key MapLibre's native asset loader resolves.
const String kParchmentStyleAsset =
    'packages/feature_map/assets/map/parchment_style.json';

/// Public copy of the parchment style for MapLibre offline region downloads,
/// which require the style by URL. Mirrors `assets/map/parchment_style.json`
/// from the public repo; push asset changes before using offline downloads.
const String kParchmentStyleUrl =
    'https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/'
    'app/packages/feature_map/assets/map/parchment_style.json';
