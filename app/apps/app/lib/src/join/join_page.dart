import 'dart:async';
import 'dart:math';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Landing screen for ride invites: scanned QRs, typed codes and deep links
/// (`thenavigator://join/CODE`) all arrive here before joining the room.
class JoinPage extends ConsumerStatefulWidget {
  const JoinPage({super.key, required this.code});

  final String code;

  @override
  ConsumerState<JoinPage> createState() => _JoinPageState();
}

class _JoinPageState extends ConsumerState<JoinPage> {
  final _riderController = TextEditingController();
  bool _awaitingJoin = false;
  bool _leavingFirst = false;
  late final String? _code;

  @override
  void initState() {
    super.initState();
    _code = parseRideCode(widget.code);
    final saved = ref.read(appPreferencesProvider).riderName.trim();
    _riderController.text = saved.isEmpty ? _suggestHandle() : saved;
  }

  String _suggestHandle() => 'Rider ${100 + Random().nextInt(900)}';

  @override
  void dispose() {
    _riderController.dispose();
    super.dispose();
  }

  void _rememberRider() {
    final name = _riderController.text.trim();
    if (name.isEmpty) return;
    final prefs = ref.read(appPreferencesProvider);
    if (prefs.riderName != name) unawaited(prefs.setRiderName(name));
  }

  Future<void> _join() async {
    final code = _code;
    if (code == null || _awaitingJoin || _leavingFirst) return;
    FocusScope.of(context).unfocus();
    _rememberRider();
    setState(() {
      _awaitingJoin = true;
      ref.read(rideSessionProvider.notifier).clearError();
    });
    await ref.read(rideSessionProvider.notifier).joinRoom(
          code: code,
          riderName: _riderController.text,
        );
    if (!mounted) return;
    final state = ref.read(rideSessionProvider);
    if (!state.inRoom && _awaitingJoin) {
      setState(() => _awaitingJoin = false);
    }
  }

  Future<void> _leaveAndJoin() async {
    final code = _code;
    if (code == null || _awaitingJoin || _leavingFirst) return;
    FocusScope.of(context).unfocus();
    _rememberRider();
    setState(() {
      _leavingFirst = true;
      ref.read(rideSessionProvider.notifier).clearError();
    });
    await ref.read(rideSessionProvider.notifier).leaveRoom();
    if (!mounted) return;
    if (ref.read(rideSessionProvider).inRoom) {
      // Leaving failed — stay in the current ride.
      setState(() => _leavingFirst = false);
      return;
    }
    setState(() {
      _leavingFirst = false;
      _awaitingJoin = true;
    });
    await ref.read(rideSessionProvider.notifier).joinRoom(
          code: code,
          riderName: _riderController.text,
        );
    if (!mounted) return;
    final state = ref.read(rideSessionProvider);
    if (!state.inRoom && _awaitingJoin) {
      setState(() => _awaitingJoin = false);
    }
  }

  void _leavePage() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    ref.listen<RideSessionState>(rideSessionProvider, (_, next) {
      if (!_awaitingJoin) return;
      if (next.inRoom && next.room?.code == code) {
        _awaitingJoin = false;
        context.go('/navigator');
      }
    });
    final session = ref.watch(rideSessionProvider);
    final busy = _awaitingJoin || _leavingFirst || session.busy;

    return Scaffold(
      backgroundColor: NavColors.parchment,
      body: ParchmentScaffold(
        title: 'Join a ride',
        subtitle: 'Ride invite',
        showBack: Navigator.of(context).canPop(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      child: Column(
                        children: [
                          Container(
                            width: 92,
                            height: 92,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  NavColors.parchmentLight,
                                  NavColors.parchment.withValues(alpha: 0.4),
                                ],
                              ),
                              border: Border.all(
                                color: NavColors.sepiaInkSoft,
                                width: 1.4,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x334A3620),
                                  offset: Offset(0, 6),
                                  blurRadius: 16,
                                  spreadRadius: -4,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.how_to_reg_outlined,
                              size: 52,
                              color: NavColors.sepiaInk,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const NavBadge(
                            label: 'Ride invite',
                            color: NavColors.forest,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (code == null)
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: _InviteCard(
                          icon: Icons.link_off,
                          title: 'Invite not recognised',
                          subtitle: 'That link has no ride code',
                          children: [
                            const Text(
                              'Ask the host to share a fresh ride QR or the '
                              '6-character room code.',
                              style: NavTypography.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            NavButton(
                              label: 'Open QR Space',
                              icon: Icons.qr_code_scanner,
                              onPressed: () => context.go('/qr-space'),
                            ),
                            const SizedBox(height: 10),
                            NavButton(
                              label: 'Back to Home',
                              icon: Icons.home_outlined,
                              variant: NavButtonVariant.outlined,
                              onPressed: () => context.go('/home'),
                            ),
                          ],
                        ),
                      )
                    else if (session.inRoom && session.room!.code == code)
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: _InviteCard(
                          icon: Icons.check_circle_outline,
                          title: 'Already in this ride',
                          subtitle: session.room!.name.toUpperCase(),
                          children: [
                            const Text(
                              'You are riding in this room already — the shared '
                              'map is waiting.',
                              style: NavTypography.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            NavButton(
                              label: 'Open live map',
                              icon: Icons.explore_outlined,
                              onPressed: () => context.go('/navigator'),
                            ),
                          ],
                        ),
                      )
                    else if (session.inRoom)
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: _InviteCard(
                          icon: Icons.swap_horiz,
                          title: 'You are in another ride',
                          subtitle: session.room!.name.toUpperCase(),
                          children: [
                            if (session.error != null) ...[
                              _ErrorBanner(message: session.error!),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              'Leave “${session.room!.name}” to join room $code.',
                              style: NavTypography.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            NavButton(
                              label: 'Leave & join',
                              icon: Icons.swap_horiz,
                              onPressed: busy ? null : _leaveAndJoin,
                            ),
                            const SizedBox(height: 10),
                            NavButton(
                              label: 'Keep riding',
                              icon: Icons.explore_outlined,
                              variant: NavButtonVariant.outlined,
                              onPressed:
                                  busy ? null : () => context.go('/navigator'),
                            ),
                          ],
                        ),
                      )
                    else
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 60),
                        child: _InviteCard(
                          icon: Icons.login,
                          title: 'Join room',
                          subtitle: 'Invited by QR or link',
                          children: [
                            if (session.error != null) ...[
                              _ErrorBanner(message: session.error!),
                              const SizedBox(height: 12),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color:
                                    NavColors.sepiaInk.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: NavColors.inkLineStrong,
                                  width: 1.1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    code,
                                    textAlign: TextAlign.center,
                                    style: NavTypography.displaySmall.copyWith(
                                      fontSize: 32,
                                      letterSpacing: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'ROOM CODE',
                                    style: NavTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _riderController,
                              enabled: !busy,
                              maxLength: 24,
                              textCapitalization: TextCapitalization.words,
                              style: NavTypography.bodyMedium,
                              decoration: _fieldDecoration(
                                label: 'Your rider name',
                                hint: 'e.g. Arjun on the Duke',
                                icon: Icons.person_outline,
                              ),
                              onChanged: (_) => ref
                                  .read(rideSessionProvider.notifier)
                                  .clearError(),
                            ),
                            const SizedBox(height: 4),
                            NavButton(
                              label: 'Join ride',
                              icon: Icons.login,
                              onPressed: busy ? null : _join,
                            ),
                            if (busy)
                              const Padding(
                                padding: EdgeInsets.only(top: 14),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: NavColors.rust,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Joining the ride…',
                                      style: NavTypography.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    NavButton(
                      label: 'Not now',
                      icon: Icons.close,
                      variant: NavButtonVariant.ghost,
                      onPressed: busy ? null : _leavePage,
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Text(
                        'Invites open The Navigator straight onto the ride join '
                        'screen.',
                        style: NavTypography.caption,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration({
  required String label,
  String? hint,
  IconData? icon,
}) {
  return InputDecoration(
    labelText: label,
    labelStyle: NavTypography.caption,
    hintText: hint,
    hintStyle: NavTypography.caption,
    counterText: '',
    prefixIcon: icon == null ? null : Icon(icon, color: NavColors.sepiaInkSoft),
    filled: true,
    fillColor: NavColors.parchment.withValues(alpha: 0.8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NavColors.inkLineStrong, width: 1.3),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NavColors.sepiaInk, width: 1.8),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NavColors.inkLine, width: 1.3),
    ),
  );
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NavColors.parchmentLight, NavColors.parchment],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: NavColors.sepiaInk, width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E4A3620),
            offset: Offset(0, 4),
            blurRadius: 12,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NavColors.rust.withValues(alpha: 0.12),
                  border: Border.all(color: NavColors.inkLineStrong, width: 1),
                ),
                child: Icon(icon, size: 20, color: NavColors.rust),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: NavTypography.labelLarge.copyWith(
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(subtitle, style: NavTypography.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NavColors.rust.withValues(alpha: 0.1),
        border: Border.all(color: NavColors.rust, width: 1.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: NavColors.rust,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: NavTypography.bodySmall.copyWith(
                color: NavColors.rust,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
