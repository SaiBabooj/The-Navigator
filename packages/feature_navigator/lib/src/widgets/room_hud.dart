import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/rider.dart';
import '../providers/navigator_providers.dart';
import '../providers/ride_session.dart';
import '../services/location_tracker.dart';

const _selfColor = '#A0452E';
const _hostColor = '#4F6F3E';
const _riderColor = '#4A3620';

/// Live room surface: parchment map with realtime rider markers and a
/// minimal glance-readable HUD (room code, rider count, roster, leave/end).
class RoomHud extends ConsumerStatefulWidget {
  const RoomHud({super.key});

  @override
  ConsumerState<RoomHud> createState() => _RoomHudState();
}

class _RoomHudState extends ConsumerState<RoomHud> {
  MapLibreMapController? _map;
  bool _styleLoaded = false;
  bool _didAutoFit = false;
  bool _syncing = false;
  bool _syncQueued = false;
  final Map<String, Circle> _circles = {};

  void _onMapCreated(MapLibreMapController controller) {
    _map = controller;
  }

  void _onStyleLoaded() {
    _styleLoaded = true;
    _syncMarkers();
  }

  Future<void> _syncMarkers() async {
    final map = _map;
    if (map == null || !_styleLoaded) return;
    if (_syncing) {
      _syncQueued = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _syncQueued = false;
        await _applyMarkers(ref.read(rideSessionProvider));
      } while (_syncQueued && mounted);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _applyMarkers(RideSessionState session) async {
    final map = _map;
    if (map == null || !_styleLoaded) return;

    final desired =
        <String, ({double lat, double lng, String color, double radius})>{};
    for (final rider in session.riders) {
      final loc = _locationForRider(rider, session);
      if (loc == null) continue;
      desired[rider.userId] = (
        lat: loc.$1,
        lng: loc.$2,
        color: _markerColor(rider, session.myUserId),
        radius: _markerRadius(rider, session.myUserId),
      );
    }
    final myId = session.myUserId;
    final myFix = session.myFix;
    if (myId != null && myFix != null && !desired.containsKey(myId)) {
      // Own roster row may not have arrived over realtime yet.
      desired[myId] = (
        lat: myFix.latitude,
        lng: myFix.longitude,
        color: _selfColor,
        radius: 9.5,
      );
    }

    final gone = <Circle>[];
    _circles.removeWhere((userId, circle) {
      if (desired.containsKey(userId)) return false;
      gone.add(circle);
      return true;
    });
    if (gone.isNotEmpty) {
      try {
        await map.removeCircles(gone);
      } catch (_) {}
    }

    final addIds = <String>[];
    final addOptions = <CircleOptions>[];
    for (final entry in desired.entries) {
      final options = CircleOptions(
        geometry: LatLng(entry.value.lat, entry.value.lng),
        circleColor: entry.value.color,
        circleRadius: entry.value.radius,
        circleStrokeColor: '#F4E8C8',
        circleStrokeWidth: 3.0,
      );
      final existing = _circles[entry.key];
      if (existing == null) {
        addIds.add(entry.key);
        addOptions.add(options);
      } else {
        try {
          await map.updateCircle(existing, options);
        } catch (_) {}
      }
    }
    if (addOptions.isNotEmpty) {
      try {
        final added = await map.addCircles(addOptions);
        for (var i = 0; i < added.length && i < addIds.length; i++) {
          _circles[addIds[i]] = added[i];
        }
      } catch (_) {}
    }

    if (!_didAutoFit && desired.isNotEmpty) {
      _didAutoFit = true;
      await _animateTo([
        for (final d in desired.values) LatLng(d.lat, d.lng),
      ]);
    }
  }

  String _markerColor(Rider rider, String? myId) {
    if (rider.userId == myId) return _selfColor;
    if (rider.isHost) return _hostColor;
    return _riderColor;
  }

  double _markerRadius(Rider rider, String? myId) {
    if (rider.userId == myId) return 9.5;
    if (rider.isHost) return 9.0;
    return 8.0;
  }

  Future<void> _fitRiders() async {
    final session = ref.read(rideSessionProvider);
    final points = <LatLng>[];
    for (final rider in session.riders) {
      final loc = _locationForRider(rider, session);
      if (loc != null) points.add(LatLng(loc.$1, loc.$2));
    }
    final myFix = session.myFix;
    if (myFix != null) points.add(LatLng(myFix.latitude, myFix.longitude));
    await _animateTo(points);
  }

  Future<void> _animateTo(List<LatLng> points) async {
    final map = _map;
    if (map == null || points.isEmpty) return;
    if (points.length == 1) {
      try {
        await map.animateCamera(CameraUpdate.newLatLngZoom(points.first, 14));
      } catch (_) {}
      return;
    }
    var minLat = points.first.latitude;
    var maxLat = minLat;
    var minLng = points.first.longitude;
    var maxLng = minLng;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    final center = LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
    if ((maxLat - minLat) < 0.001 && (maxLng - minLng) < 0.001) {
      try {
        await map.animateCamera(CameraUpdate.newLatLngZoom(center, 14));
      } catch (_) {}
      return;
    }
    try {
      await map.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          left: 48,
          top: 170,
          right: 48,
          bottom: 250,
        ),
      );
    } catch (_) {}
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Room code $code copied',
            style: NavTypography.bodyMedium.copyWith(
              color: NavColors.parchmentLight,
            ),
          ),
          backgroundColor: NavColors.sepiaInk,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _showRoomQr(RoomQrBuilder builder) async {
    final room = ref.read(rideSessionProvider).room;
    if (room == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => builder(
        sheetContext,
        code: room.code,
        roomName: room.name,
      ),
    );
  }

  Future<void> _confirmEndRide() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: NavColors.parchmentLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.6),
        ),
        title: const Text('End the ride?', style: NavTypography.accentTitle),
        content: const Text(
          'Every rider will be dropped out of the room and the shared map will stop updating.',
          style: NavTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP RIDING'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: NavColors.rust,
              foregroundColor: NavColors.parchmentLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text('END RIDE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(rideSessionProvider.notifier).endRoom();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<RideSessionState>(rideSessionProvider, (_, next) {
      if (next.inRoom) _syncMarkers();
    });
    final session = ref.watch(rideSessionProvider);
    if (session.room == null) return const SizedBox.shrink();
    final canvasBuilder = ref.watch(roomCanvasBuilderProvider);
    final qrBuilder = ref.watch(roomQrBuilderProvider);
    final notifier = ref.read(rideSessionProvider.notifier);

    return Scaffold(
      backgroundColor: NavColors.parchment,
      body: Stack(
        fit: StackFit.expand,
        children: [
          canvasBuilder(
            context,
            onMapCreated: _onMapCreated,
            onStyleLoaded: _onStyleLoaded,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: _TopHudCard(
                      session: session,
                      onCopyCode: _copyCode,
                      onShowQr: qrBuilder == null
                          ? null
                          : () => _showRoomQr(qrBuilder),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _FitButton(onTap: _fitRiders),
                        ),
                      ),
                      _RidersPanel(
                        session: session,
                        onEnableLocation: notifier.enableLocation,
                        onLeave: session.busy ? null : notifier.leaveRoom,
                        onEnd: session.busy ? null : _confirmEndRide,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

(double, double)? _locationForRider(Rider rider, RideSessionState session) {
  if (rider.userId == session.myUserId) {
    final fix = session.myFix;
    if (fix != null) return (fix.latitude, fix.longitude);
  }
  final loc = rider.location;
  if (loc != null) return (loc.latitude, loc.longitude);
  return null;
}

double _haversineMeters(
  double lat1,
  double lng1,
  double lat2,
  double lng2,
) {
  const earthRadius = 6371000.0;
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * earthRadius * math.asin(math.sqrt(a));
}

String _formatDistance(double meters) {
  if (meters >= 10000) return '${(meters / 1000).round()} km';
  if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
  return '${meters.round()} m';
}

BoxDecoration _hudDecoration({required double radius}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: NavColors.sepiaInk, width: 1.4),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [NavColors.parchmentLight, NavColors.parchment],
    ),
    boxShadow: const [
      BoxShadow(
        color: Color(0x4D4A3620),
        offset: Offset(0, 6),
        blurRadius: 16,
        spreadRadius: -4,
      ),
    ],
  );
}

class _TopHudCard extends StatelessWidget {
  const _TopHudCard({
    required this.session,
    required this.onCopyCode,
    required this.onShowQr,
  });

  final RideSessionState session;
  final ValueChanged<String> onCopyCode;
  final VoidCallback? onShowQr;

  @override
  Widget build(BuildContext context) {
    final room = session.room!;
    final count = session.riders.isEmpty ? 1 : session.riders.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: _hudDecoration(radius: 18),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.forest.withValues(alpha: 0.14),
              border: Border.all(color: NavColors.inkLineStrong, width: 1),
            ),
            child: const Icon(
              Icons.explore_outlined,
              size: 21,
              color: NavColors.forest,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name.toUpperCase(),
                  style: NavTypography.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    _CodeChip(
                      code: room.code,
                      onCopy: () => onCopyCode(room.code),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Host · ${room.hostName}',
                        style: NavTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (onShowQr != null) ...[
            _QrActionButton(onTap: onShowQr!),
            const SizedBox(width: 6),
          ],
          _RiderCountPill(count: count),
        ],
      ),
    );
  }
}

class _QrActionButton extends StatelessWidget {
  const _QrActionButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.92,
      child: Tooltip(
        message: 'Show join QR',
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [NavColors.parchmentLight, NavColors.parchment],
            ),
            border: Border.all(color: NavColors.sepiaInk, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x334A3620),
                offset: Offset(0, 3),
                blurRadius: 8,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: const Icon(
                Icons.qr_code_2,
                size: 19,
                color: NavColors.sepiaInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CodeChip extends StatelessWidget {
  const _CodeChip({required this.code, required this.onCopy});

  final String code;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.93,
      child: Tooltip(
        message: 'Copy room code',
        child: Material(
          color: NavColors.sepiaInk,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onCopy,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 3, 6, 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    code,
                    style: NavTypography.labelLarge.copyWith(
                      color: NavColors.parchmentLight,
                      letterSpacing: 2.4,
                      fontSize: 15,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.copy_rounded,
                    size: 13,
                    color: NavColors.parchmentLight,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RiderCountPill extends StatelessWidget {
  const _RiderCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: NavColors.sepiaInk,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.groups, size: 16, color: NavColors.parchmentLight),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: NavTypography.labelLarge.copyWith(
              color: NavColors.parchmentLight,
              fontSize: 16,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _FitButton extends StatelessWidget {
  const _FitButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.92,
      child: Tooltip(
        message: 'Frame all riders',
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [NavColors.parchmentLight, NavColors.parchment],
            ),
            border: Border.all(color: NavColors.sepiaInk, width: 1.3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4D4A3620),
                offset: Offset(0, 4),
                blurRadius: 12,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: const Icon(
                Icons.fit_screen,
                size: 22,
                color: NavColors.sepiaInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RidersPanel extends StatelessWidget {
  const _RidersPanel({
    required this.session,
    required this.onEnableLocation,
    required this.onLeave,
    required this.onEnd,
  });

  final RideSessionState session;
  final VoidCallback onEnableLocation;
  final VoidCallback? onLeave;
  final VoidCallback? onEnd;

  String? _locationWarning(LocationAccess? access) {
    switch (access) {
      case LocationAccess.granted:
      case null:
        return null;
      case LocationAccess.denied:
        return 'Allow GPS so riders can see you on the map';
      case LocationAccess.deniedForever:
        return 'GPS is blocked — enable location for The Navigator in settings';
      case LocationAccess.serviceDisabled:
        return 'Location services are off — turn on GPS to share your position';
    }
  }

  @override
  Widget build(BuildContext context) {
    final riders = session.riders;
    final warning = _locationWarning(session.locationAccess);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: _hudDecoration(radius: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (warning != null) ...[
            _LocationWarningRow(message: warning, onEnable: onEnableLocation),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Text(
                'ON THE ROAD',
                style: NavTypography.accentLabel.copyWith(
                  fontSize: 10,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(width: 8),
              if (session.error != null)
                Expanded(
                  child: Text(
                    session.error!,
                    style: NavTypography.caption.copyWith(
                      color: NavColors.rust,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (riders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Linking up with riders…',
                style: NavTypography.bodySmall,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 210),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: riders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) =>
                    _RiderRow(rider: riders[index], session: session),
              ),
            ),
          const SizedBox(height: 10),
          NavButton(
            label: session.isHost ? 'End ride' : 'Leave ride',
            icon: session.isHost ? Icons.stop_circle_outlined : Icons.logout,
            variant: session.isHost
                ? NavButtonVariant.primary
                : NavButtonVariant.outlined,
            onPressed: session.isHost ? onEnd : onLeave,
          ),
        ],
      ),
    );
  }
}

class _LocationWarningRow extends StatelessWidget {
  const _LocationWarningRow({required this.message, required this.onEnable});

  final String message;
  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: NavColors.rust.withValues(alpha: 0.08),
        border: Border.all(
          color: NavColors.rust.withValues(alpha: 0.6),
          width: 1.1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_off_outlined,
            size: 18,
            color: NavColors.rust,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: NavTypography.caption.copyWith(
                color: NavColors.rust,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PressScale(
            scale: 0.93,
            child: Material(
              color: NavColors.rust,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onEnable,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    'ENABLE',
                    style: NavTypography.caption.copyWith(
                      color: NavColors.parchmentLight,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RiderRow extends StatelessWidget {
  const _RiderRow({required this.rider, required this.session});

  final Rider rider;
  final RideSessionState session;

  @override
  Widget build(BuildContext context) {
    final isSelf = rider.userId == session.myUserId;
    final isHost = rider.isHost;
    final accent = isSelf
        ? NavColors.rust
        : (isHost ? NavColors.forest : NavColors.sepiaInk);

    final loc = _locationForRider(rider, session);
    final myFix = session.myFix;
    final String trailing;
    if (isSelf) {
      trailing = loc != null ? 'LIVE' : 'WAIT';
    } else if (loc != null && myFix != null) {
      trailing = _formatDistance(
        _haversineMeters(myFix.latitude, myFix.longitude, loc.$1, loc.$2),
      );
    } else if (loc != null) {
      trailing = '—';
    } else {
      trailing = 'WAIT';
    }

    final String subtitle;
    if (isSelf) {
      subtitle = loc != null ? 'Sharing live position' : 'Waiting for GPS fix';
    } else if (isHost) {
      subtitle = loc != null ? 'Host · sharing live' : 'Host · waiting for GPS';
    } else {
      subtitle = loc != null ? 'Sharing live' : 'Waiting for GPS';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: NavColors.sepiaInk.withValues(alpha: isSelf ? 0.07 : 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelf
              ? NavColors.rust.withValues(alpha: 0.45)
              : NavColors.inkLine,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            child: Icon(
              isHost ? Icons.star_rounded : Icons.person_outline,
              size: 18,
              color: NavColors.parchmentLight,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        rider.displayName,
                        style: NavTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isHost) ...[
                      const SizedBox(width: 6),
                      const _RoleChip(label: 'HOST', color: NavColors.forest),
                    ],
                    if (isSelf) ...[
                      const SizedBox(width: 6),
                      const _RoleChip(label: 'YOU', color: NavColors.rust),
                    ],
                  ],
                ),
                Text(
                  subtitle,
                  style: NavTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            trailing,
            style: NavTypography.labelLarge.copyWith(
              fontSize: 14,
              letterSpacing: 0.8,
              color: isSelf ? NavColors.rust : NavColors.sepiaInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: NavTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 9.5,
          letterSpacing: 0.8,
          height: 1.1,
        ),
      ),
    );
  }
}
