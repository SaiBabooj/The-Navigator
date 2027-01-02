import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ride_room.dart';
import '../models/rider.dart';
import 'ride_room_service.dart';

/// [RideRoomService] backed by Supabase Postgres + Realtime.
///
/// Tables and policies come from `supabase/migrations/0001_phase2_ride_rooms.sql`.
class SupabaseRideRoomService implements RideRoomService {
  SupabaseRideRoomService(this._client);

  final SupabaseClient _client;

  // No I, O, 0 or 1 so codes are easy to read out loud over intercom.
  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  @override
  Future<String> ensureSignedIn() async {
    final existing = _client.auth.currentUser;
    if (existing != null) return existing.id;
    try {
      final response = await _client.auth.signInAnonymously();
      final id = response.user?.id;
      if (id == null) {
        throw const RideRoomException('Could not start a rider session');
      }
      return id;
    } on AuthException catch (e) {
      if (e.code == 'anonymous_provider_disabled') {
        throw const RideRoomException(
          'Ride rooms are not switched on yet — enable anonymous sign-in in Supabase',
        );
      }
      throw const RideRoomException(
        'Could not sign in to ride rooms — try again',
      );
    } catch (_) {
      throw const RideRoomException(
        'Could not reach the ride server — check your connection',
      );
    }
  }

  @override
  Future<RideRoom> createRoom({
    required String name,
    required String hostName,
  }) async {
    final userId = await ensureSignedIn();
    try {
      for (var attempt = 0; attempt < 4; attempt++) {
        final code = _generateCode();
        try {
          final row = await _client
              .from('rooms')
              .insert({
                'code': code,
                'name': name,
                'host_id': userId,
                'host_name': hostName,
              })
              .select()
              .single();
          final room = RideRoom.fromRow(row);
          await _client.from('room_members').insert({
            'room_id': room.id,
            'user_id': userId,
            'display_name': hostName,
            'role': 'host',
          });
          return room;
        } on PostgrestException catch (e) {
          // Unique violation on the room code: draw a fresh code and retry.
          if (e.code == '23505') continue;
          rethrow;
        }
      }
    } on RideRoomException {
      rethrow;
    } on PostgrestException catch (e) {
      throw RideRoomException(_dataMessage(e));
    } catch (_) {
      throw const RideRoomException(
        'Could not reach the ride server — check your connection',
      );
    }
    throw const RideRoomException('Could not reserve a room code — try again');
  }

  @override
  Future<RideRoom> joinByCode({
    required String code,
    required String displayName,
  }) async {
    final userId = await ensureSignedIn();
    try {
      final rows = await _client
          .from('rooms')
          .select()
          .eq('code', code)
          .eq('status', 'active')
          .limit(1);
      if (rows.isEmpty) {
        throw const RideRoomException('No active ride found for that code');
      }
      final room = RideRoom.fromRow(rows.first);
      await _client.from('room_members').upsert(
        {
          'room_id': room.id,
          'user_id': userId,
          'display_name': displayName,
          'role': room.hostId == userId ? 'host' : 'rider',
          'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'room_id,user_id',
      );
      return room;
    } on RideRoomException {
      rethrow;
    } on PostgrestException catch (e) {
      throw RideRoomException(_dataMessage(e));
    } catch (_) {
      throw const RideRoomException(
        'Could not reach the ride server — check your connection',
      );
    }
  }

  @override
  Stream<List<Rider>> watchRiders(String roomId) {
    late final StreamController<List<Rider>> controller;
    RealtimeChannel? channel;
    final members = <String, ({String displayName, String role})>{};
    final locations = <String, RiderLocation>{};
    var closed = false;

    void emit() {
      if (closed) return;
      final riders = [
        for (final entry in members.entries)
          Rider(
            userId: entry.key,
            displayName: entry.value.displayName,
            role: entry.value.role,
            location: locations[entry.key],
          ),
      ]..sort((a, b) {
          if (a.isHost != b.isHost) return a.isHost ? -1 : 1;
          return a.displayName
              .toLowerCase()
              .compareTo(b.displayName.toLowerCase());
        });
      controller.add(riders);
    }

    Future<void> start() async {
      try {
        final memberRows =
            await _client.from('room_members').select().eq('room_id', roomId);
        final locationRows = await _client
            .from('rider_locations')
            .select()
            .eq('room_id', roomId);
        if (closed) return;
        for (final row in memberRows) {
          final userId = row['user_id'] as String;
          members[userId] = (
            displayName: (row['display_name'] as String?) ?? 'Rider',
            role: (row['role'] as String?) ?? 'rider',
          );
        }
        for (final row in locationRows) {
          final userId = row['user_id'] as String;
          locations[userId] = RiderLocation.fromRow(row);
        }
        emit();
      } catch (_) {
        if (!closed) {
          controller.addError(
            const RideRoomException('Could not load the riders'),
          );
        }
      }
      if (closed) return;

      const filterType = PostgresChangeFilterType.eq;
      channel = _client
          .channel('ride-room-$roomId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'room_members',
            filter: PostgresChangeFilter(
              type: filterType,
              column: 'room_id',
              value: roomId,
            ),
            callback: (payload) {
              if (payload.eventType == PostgresChangeEvent.delete) {
                final userId = payload.oldRecord['user_id'] as String?;
                if (userId != null) {
                  members.remove(userId);
                  locations.remove(userId);
                }
              } else {
                final row = payload.newRecord;
                final userId = row['user_id'] as String?;
                if (userId != null) {
                  members[userId] = (
                    displayName: (row['display_name'] as String?) ?? 'Rider',
                    role: (row['role'] as String?) ?? 'rider',
                  );
                }
              }
              emit();
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'rider_locations',
            filter: PostgresChangeFilter(
              type: filterType,
              column: 'room_id',
              value: roomId,
            ),
            callback: (payload) {
              if (payload.eventType == PostgresChangeEvent.delete) {
                final userId = payload.oldRecord['user_id'] as String?;
                if (userId != null) locations.remove(userId);
              } else {
                final row = payload.newRecord;
                final userId = row['user_id'] as String?;
                if (userId != null) {
                  locations[userId] = RiderLocation.fromRow(row);
                }
              }
              emit();
            },
          )
          .subscribe();
    }

    controller = StreamController<List<Rider>>(
      onListen: start,
      onCancel: () {
        closed = true;
        final active = channel;
        channel = null;
        if (active != null) unawaited(_client.removeChannel(active));
      },
    );
    return controller.stream;
  }

  @override
  Stream<RideRoom> watchRoom(String roomId) {
    late final StreamController<RideRoom> controller;
    RealtimeChannel? channel;
    var closed = false;

    controller = StreamController<RideRoom>(
      onListen: () {
        channel = _client
            .channel('ride-room-meta-$roomId')
            .onPostgresChanges(
              event: PostgresChangeEvent.update,
              schema: 'public',
              table: 'rooms',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'id',
                value: roomId,
              ),
              callback: (payload) {
                if (closed || payload.newRecord.isEmpty) return;
                controller.add(RideRoom.fromRow(payload.newRecord));
              },
            )
            .subscribe();
      },
      onCancel: () {
        closed = true;
        final active = channel;
        channel = null;
        if (active != null) unawaited(_client.removeChannel(active));
      },
    );
    return controller.stream;
  }

  @override
  Future<void> publishLocation({
    required String roomId,
    required LocationFix fix,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await _client.from('rider_locations').upsert(
        {
          'room_id': roomId,
          'user_id': userId,
          'lat': fix.latitude,
          'lng': fix.longitude,
          'heading': fix.heading,
          'speed': fix.speed,
          'accuracy': fix.accuracy,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'room_id,user_id',
      );
    } catch (_) {
      // Best effort: the next fix supersedes a dropped one.
    }
  }

  @override
  Future<void> leaveRoom(String roomId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await _client
          .from('rider_locations')
          .delete()
          .eq('room_id', roomId)
          .eq('user_id', userId);
      await _client
          .from('room_members')
          .delete()
          .eq('room_id', roomId)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      throw RideRoomException(_dataMessage(e));
    } catch (_) {
      throw const RideRoomException(
        'Could not reach the ride server — check your connection',
      );
    }
  }

  @override
  Future<void> endRoom(String roomId) async {
    await ensureSignedIn();
    try {
      await _client.from('rooms').update({
        'status': 'ended',
        'ended_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', roomId);
    } on RideRoomException {
      rethrow;
    } on PostgrestException catch (e) {
      throw RideRoomException(_dataMessage(e));
    } catch (_) {
      throw const RideRoomException(
        'Could not reach the ride server — check your connection',
      );
    }
  }

  String _generateCode() {
    final random = Random.secure();
    return List.generate(
      6,
      (_) => _codeAlphabet[random.nextInt(_codeAlphabet.length)],
    ).join();
  }

  String _dataMessage(PostgrestException e) {
    final code = e.code;
    if (code == '42P01' || code == 'PGRST205') {
      return 'Ride rooms are not set up yet — run the Phase 2 migration in Supabase';
    }
    if (code == '42501') {
      return 'Ride room permissions are not set up yet — re-run the migration';
    }
    return 'The ride server rejected the request — try again';
  }
}
