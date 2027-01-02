import 'dart:async';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ride_history_format.dart';
import '../settings/app_settings.dart';

/// Home hub: the rider's launchpad. Live ride state, quick actions and the
/// local logbook, framed by a living Dune horizon.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(String location) {
    HapticFeedback.selectionClick();
    context.go(location);
  }

  Future<void> _refresh() async {
    unawaited(HapticFeedback.mediumImpact());
    playSandstorm(context);
    ref.read(rideHistoryProvider.notifier).refresh();
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Dusted off — all caught up')),
      );
  }

  void _openSettings() {
    HapticFeedback.selectionClick();
    context.push('/settings');
  }

  void _openStart() {
    HapticFeedback.selectionClick();
    context.push('/start');
  }

  void _rejoin(String code) {
    HapticFeedback.selectionClick();
    context.push('/join/$code');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(rideSessionProvider);
    final history = ref.watch(rideHistoryProvider);
    final riderName = ref.watch(riderNameProvider);

    ref.listen<RideSessionState>(rideSessionProvider, (previous, next) {
      if (previous?.inRoom != next.inRoom ||
          previous?.room?.code != next.room?.code) {
        ref.read(rideHistoryProvider.notifier).refresh();
      }
    });

    final visibleHistory = history.take(3).toList();

    return ParchmentBackground(
      showVignette: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        color: NavColors.rust,
        backgroundColor: NavColors.parchmentLight,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: _HomeHero(
                scroll: _scroll,
                riderName: riderName,
                onBrandTap: _openStart,
                onSettings: _openSettings,
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (session.inRoom) ...[
                          FadeSlideIn(child: _ActiveRideCard(session: session)),
                          const SizedBox(height: 22),
                        ],
                        const _HomeSectionTitle(
                          title: 'Ride now',
                          caption: 'One tap to the road',
                        ),
                        const SizedBox(height: 12),
                        _QuickGrid(
                          tiles: [
                            _QuickTile(
                              icon: Icons.add_road,
                              title: 'Lead a ride',
                              caption: 'Open a room and share the code',
                              onTap: () => _go('/navigator'),
                            ),
                            _QuickTile(
                              icon: Icons.qr_code_scanner,
                              title: 'Join a ride',
                              caption: 'Scan a QR or type a code',
                              accent: NavColors.ochreDeep,
                              onTap: () => _go('/qr-space'),
                            ),
                            _QuickTile(
                              icon: Icons.map_outlined,
                              title: 'Plan a route',
                              caption: 'Search places, save trips offline',
                              accent: NavColors.ochreDeep,
                              onTap: () => _go('/map'),
                            ),
                            _QuickTile(
                              icon: Icons.people_alt_outlined,
                              title: 'Nearby riders',
                              caption: 'Find riders around you',
                              accent: NavColors.forest,
                              badge: 'PHASE 4',
                              onTap: () => _go('/request'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _HomeSectionTitle(
                          title: 'Recent rides',
                          caption: history.isEmpty
                              ? 'Your logbook'
                              : 'Saved on this device',
                          trailing: history.isEmpty
                              ? null
                              : _HomeLink(
                                  label: 'History',
                                  onTap: _openSettings,
                                ),
                        ),
                        const SizedBox(height: 12),
                        if (visibleHistory.isEmpty)
                          const _EmptyHistory()
                        else
                          for (final entry in visibleHistory)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _RideHistoryTile(
                                entry: entry,
                                live: session.inRoom &&
                                    session.room?.code == entry.code,
                                onTap: () => _rejoin(entry.code),
                              ),
                            ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CompassMark(
                              size: 18,
                              color: NavColors.sepiaInkFaint,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'THE NAVIGATOR · CHARTS FOR THE OPEN ROAD',
                                textAlign: TextAlign.center,
                                style: NavTypography.caption.copyWith(
                                  fontSize: 10.5,
                                  letterSpacing: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.scroll,
    required this.riderName,
    required this.onBrandTap,
    required this.onSettings,
  });

  final ScrollController scroll;
  final String riderName;
  final VoidCallback onBrandTap;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final greeting = greetingForHour(DateTime.now().hour);
    final name = riderName.trim();
    final greetingLine = name.isEmpty ? greeting : '$greeting, $name';

    return SizedBox(
      height: 416,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: scroll,
            builder: (context, _) {
              final offset =
                  scroll.hasClients ? scroll.offset.clamp(0.0, 260.0) : 0.0;
              return ClipRect(
                child: Transform.translate(
                  offset: Offset(0, offset * 0.45),
                  child: const OverflowBox(
                    maxHeight: 540,
                    alignment: Alignment.topCenter,
                    child: DuneScene(
                      height: 540,
                      sunAlignment: Alignment(0.45, -0.32),
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Open start page',
                          child: PressScale(
                            scale: 0.95,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onBrandTap,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CompassMark(
                                    size: 36,
                                    color: NavColors.leather,
                                  ),
                                  const SizedBox(width: 9),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'THE NAVIGATOR',
                                          maxLines: 1,
                                          overflow: TextOverflow.fade,
                                          softWrap: false,
                                          style: NavTypography.displaySmall
                                              .copyWith(
                                            fontSize: 23,
                                            letterSpacing: 1.8,
                                            color: NavColors.leather,
                                          ),
                                        ),
                                        Text(
                                          'CHARTS FOR THE OPEN ROAD',
                                          maxLines: 1,
                                          overflow: TextOverflow.fade,
                                          softWrap: false,
                                          style: NavTypography.accentLabel
                                              .copyWith(
                                            fontSize: 8.5,
                                            letterSpacing: 2.1,
                                            color: NavColors.spiceDeep,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PressableIcon(
                        icon: Icons.settings_outlined,
                        tooltip: 'Settings',
                        onPressed: onSettings,
                        color: NavColors.leather,
                        background:
                            NavColors.parchmentLight.withValues(alpha: 0.6),
                        size: 21,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    child: Text(
                      greetingLine.toUpperCase(),
                      style: NavTypography.accentLabel.copyWith(
                        color: NavColors.spiceDeep,
                        fontSize: 11.5,
                        letterSpacing: 2.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 70),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'WHERE TO, RIDER?',
                        maxLines: 1,
                        softWrap: false,
                        style: NavTypography.displayLarge.copyWith(
                          fontSize: 46,
                          height: 1.0,
                          letterSpacing: 1.8,
                          color: NavColors.leather,
                          shadows: [
                            Shadow(
                              color: NavColors.sunCore.withValues(alpha: 0.55),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 130),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 310),
                      child: Text(
                        'Lead the pack, scan in with your crew, or chart a '
                        'fresh route across the dunes.',
                        style: NavTypography.bodyMedium.copyWith(
                          fontSize: 16,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          color: NavColors.sepiaInk,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 92),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionTitle extends StatelessWidget {
  const _HomeSectionTitle({
    required this.title,
    required this.caption,
    this.trailing,
  });

  final String title;
  final String caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: NavTypography.accentTitle.copyWith(fontSize: 17),
              ),
              const SizedBox(height: 2),
              Text(
                caption.toUpperCase(),
                style: NavTypography.caption.copyWith(
                  fontSize: 11,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _HomeLink extends StatelessWidget {
  const _HomeLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.94,
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  style: NavTypography.caption.copyWith(
                    color: NavColors.spiceDeep,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 17,
                  color: NavColors.spiceDeep,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1),
        color: color.withValues(alpha: 0.12),
      ),
      child: Text(
        label.toUpperCase(),
        style: NavTypography.caption.copyWith(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          height: 1.1,
        ),
      ),
    );
  }
}

class _ActiveRideCard extends StatelessWidget {
  const _ActiveRideCard({required this.session});

  final RideSessionState session;

  @override
  Widget build(BuildContext context) {
    final room = session.room!;
    final riders = session.riders.isEmpty ? 1 : session.riders.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3F2B18), NavColors.leather, Color(0xFF16100B)],
        ),
        border: Border.all(
          color: NavColors.spice.withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55C25A24),
            offset: Offset(0, 8),
            blurRadius: 20,
            spreadRadius: -6,
          ),
          BoxShadow(
            color: Color(0x55241910),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NavColors.ember,
                  boxShadow: [
                    BoxShadow(
                      color: NavColors.ember.withValues(alpha: 0.8),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'RIDE LIVE',
                style: NavTypography.caption.copyWith(
                  color: NavColors.duneSun,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                ),
              ),
              const Spacer(),
              _MiniTag(
                label: session.isHost ? 'Host' : 'Rider',
                color: NavColors.duneSun,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            room.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: NavTypography.displaySmall.copyWith(
              color: NavColors.parchmentLight,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: NavColors.parchmentLight.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: NavColors.parchmentLight.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  room.code,
                  style: NavTypography.labelLarge.copyWith(
                    color: NavColors.duneSun,
                    letterSpacing: 3,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.group_outlined,
                size: 17,
                color: NavColors.parchmentLight.withValues(alpha: 0.75),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  '$riders riding',
                  style: NavTypography.bodySmall.copyWith(
                    color: NavColors.parchmentLight.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          NavButton(
            label: 'Return to ride',
            icon: Icons.explore_outlined,
            variant: NavButtonVariant.outlined,
            onPressed: () {
              HapticFeedback.selectionClick();
              context.go('/navigator');
            },
          ),
        ],
      ),
    );
  }
}

class _QuickGrid extends StatelessWidget {
  const _QuickGrid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    Widget row(Widget a, Widget b) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        ),
      );
    }

    return Column(
      children: [
        row(tiles[0], tiles[1]),
        const SizedBox(height: 12),
        row(tiles[2], tiles[3]),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.title,
    required this.caption,
    required this.onTap,
    this.badge,
    this.accent = NavColors.rust,
  });

  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback onTap;
  final String? badge;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.96,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [NavColors.parchmentLight, NavColors.parchment],
          ),
          border: Border.all(color: NavColors.sepiaInk, width: 1.25),
          boxShadow: const [
            BoxShadow(
              color: Color(0x333C2A18),
              offset: Offset(0, 5),
              blurRadius: 14,
              spreadRadius: -5,
            ),
            BoxShadow(
              color: Color(0x2E3C2A18),
              offset: Offset(0, 2),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.13),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(icon, size: 21, color: accent),
                        ),
                        const Spacer(),
                        if (badge != null)
                          _MiniTag(label: badge!, color: NavColors.ochreDeep)
                        else
                          const Icon(
                            Icons.north_east,
                            size: 16,
                            color: NavColors.sepiaInkFaint,
                          ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Text(
                      title.toUpperCase(),
                      style: NavTypography.labelLarge.copyWith(
                        fontSize: 16.5,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NavTypography.bodySmall.copyWith(
                        fontSize: 13.5,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RideHistoryTile extends StatelessWidget {
  const _RideHistoryTile({
    required this.entry,
    required this.live,
    required this.onTap,
  });

  final RideHistoryEntry entry;
  final bool live;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = live ? NavColors.rust : NavColors.ochreDeep;
    return PressScale(
      scale: 0.98,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [NavColors.parchmentLight, NavColors.parchment],
          ),
          border: Border.all(
            color: live
                ? NavColors.spice.withValues(alpha: 0.7)
                : NavColors.inkLineStrong,
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2E3C2A18),
              offset: Offset(0, 4),
              blurRadius: 12,
              spreadRadius: -5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.13),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        entry.isHost ? Icons.flag_outlined : Icons.two_wheeler,
                        size: 20,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  entry.roomName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NavTypography.labelMedium.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (live) ...[
                                const SizedBox(width: 6),
                                const _MiniTag(
                                  label: 'Live',
                                  color: NavColors.rust,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.code} · ${formatRideWhen(entry.startedAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NavTypography.caption.copyWith(
                              fontSize: 12.5,
                              color: NavColors.sepiaInkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: NavColors.sepiaInkFaint,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: NavColors.parchmentLight.withValues(alpha: 0.45),
        border: Border.all(color: NavColors.inkLineStrong, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.sepiaInk.withValues(alpha: 0.07),
              border: Border.all(color: NavColors.inkLine, width: 1),
            ),
            child: const Icon(
              Icons.history_toggle_off,
              size: 21,
              color: NavColors.sepiaInkSoft,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No rides logged yet. Lead or join a room and it lands here.',
              style: NavTypography.bodySmall.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
