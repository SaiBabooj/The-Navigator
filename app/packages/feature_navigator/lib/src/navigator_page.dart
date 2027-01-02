import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/ride_session.dart';
import 'widgets/room_hud.dart';
import 'widgets/room_lobby.dart';

/// Navigator module entry point: lobby when on foot, live room HUD while riding.
class NavigatorPage extends ConsumerWidget {
  const NavigatorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(rideSessionProvider);
    if (session.inRoom) return const RoomHud();
    return const RoomLobby();
  }
}
