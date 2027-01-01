/// Ride-invite link format shared by generated QRs, the scanner and the app's
/// deep-link router: `thenavigator://join/ABC123`.
const String kJoinLinkScheme = 'thenavigator';
const String kJoinLinkHost = 'join';

final RegExp _roomCodePattern = RegExp(r'^[A-Za-z0-9]{6}$');

bool isValidRoomCode(String raw) => _roomCodePattern.hasMatch(raw.trim());

/// Canonical deep link encoded in ride QRs.
String roomJoinLink(String code) =>
    '$kJoinLinkScheme://$kJoinLinkHost/${code.trim().toUpperCase()}';

/// Extracts the 6-character ride code from a scanned QR payload, a deep link
/// or a hand-typed code. Returns null when [raw] is not a ride invite.
String? parseRideCode(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (_roomCodePattern.hasMatch(trimmed)) return trimmed.toUpperCase();

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

  if (uri.scheme == kJoinLinkScheme) {
    final candidate = segments.isNotEmpty ? segments.last : uri.host;
    return _roomCodePattern.hasMatch(candidate)
        ? candidate.toUpperCase()
        : null;
  }

  if (segments.isEmpty) return null;
  final candidate = segments.last;
  if (!_roomCodePattern.hasMatch(candidate)) return null;

  final joinSegment = segments.length >= 2 &&
      segments[segments.length - 2].toLowerCase() == kJoinLinkHost;
  final navigatorHost = uri.host.toLowerCase() == 'thenavigator.app';
  if (joinSegment || (navigatorHost && uri.scheme.startsWith('http'))) {
    return candidate.toUpperCase();
  }
  return null;
}
