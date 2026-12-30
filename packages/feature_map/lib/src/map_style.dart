/// Bundled copy of the parchment style for the live canvas (works offline).
const String kParchmentStyleAsset = 'assets/map/parchment_style.json';

/// Public copy of the parchment style for MapLibre offline region downloads,
/// which require the style by URL. Mirrors `assets/map/parchment_style.json`
/// from the public repo; push asset changes before using offline downloads.
const String kParchmentStyleUrl =
    'https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/'
    'packages/feature_map/assets/map/parchment_style.json';
