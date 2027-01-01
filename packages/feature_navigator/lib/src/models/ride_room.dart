/// A ride room hosted by one rider; others join with the 6-character [code].
class RideRoom {
  const RideRoom({
    required this.id,
    required this.code,
    required this.name,
    required this.hostId,
    required this.hostName,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String code;
  final String name;
  final String hostId;
  final String hostName;
  final String status;
  final DateTime createdAt;

  bool get isActive => status == 'active';

  factory RideRoom.fromRow(Map<String, dynamic> row) {
    return RideRoom(
      id: row['id'] as String,
      code: row['code'] as String,
      name: row['name'] as String,
      hostId: row['host_id'] as String,
      hostName: (row['host_name'] as String?) ?? 'Host',
      status: (row['status'] as String?) ?? 'active',
      createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
