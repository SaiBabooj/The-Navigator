/// Bundled copy of the parchment style for the live canvas (works offline).
const String kParchmentStyleAsset = 'assets/map/parchment_style.json';

/// Public map style, tinted to the parchment palette.
///
/// Served from the repo so MapLibre offline region downloads can resolve it by
/// URL; mirrors the bundled asset at `assets/map/parchment_style.json`.
const String kParchmentStyleUrl =
    'https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/'
    'packages/feature_map/assets/map/parchment_style.json';
