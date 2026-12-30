/// Bundled copy of the parchment style for the live canvas (works offline).
const String kParchmentStyleAsset = 'assets/map/parchment_style.json';

/// Public copy of the parchment style for MapLibre offline region downloads,
/// which require the style by URL. The repo is private, so this mirrors
/// `assets/map/parchment_style.json` via a secret gist; update the gist
/// whenever the bundled asset changes.
const String kParchmentStyleUrl =
    'https://gist.githubusercontent.com/SaiBabooj/'
    '22ead8649ec9ee0749ac442c6731d68f/raw/parchment_style.json';
