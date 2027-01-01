import 'dart:convert';

/// One ride room the rider hosted or joined, stored locally for the logbook.
class RideHistoryEntry {
  const RideHistoryEntry({
    required this.code,
    required this.roomName,
    required this.role,
    required this.startedAt,
    this.endedAt,
    this.riders = 1,
  });

  final String code;
  final String roomName;

  /// `host` or `rider`.
  final String role;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int riders;

  bool get isHost => role == 'host';

  RideHistoryEntry copyWith({DateTime? endedAt, int? riders}) {
    return RideHistoryEntry(
      code: code,
      roomName: roomName,
      role: role,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      riders: riders ?? this.riders,
    );
  }

  String encode() {
    return jsonEncode({
      'code': code,
      'room_name': roomName,
      'role': role,
      'started_at': startedAt.toIso8601String(),
      if (endedAt != null) 'ended_at': endedAt!.toIso8601String(),
      'riders': riders,
    });
  }

  static RideHistoryEntry? tryDecode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      final code = json['code'];
      final roomName = json['room_name'];
      final role = json['role'];
      final startedAt = DateTime.tryParse('${json['started_at']}');
      if (code is! String ||
          roomName is! String ||
          role is! String ||
          startedAt == null) {
        return null;
      }
      final endedRaw = json['ended_at'];
      final riders = json['riders'];
      return RideHistoryEntry(
        code: code,
        roomName: roomName,
        role: role,
        startedAt: startedAt,
        endedAt: endedRaw is String ? DateTime.tryParse(endedRaw) : null,
        riders: riders is int && riders > 0 ? riders : 1,
      );
    } catch (_) {
      return null;
    }
  }
}
