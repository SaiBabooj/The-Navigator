import 'dart:async';
import 'dart:math';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/ride_session.dart';

/// Landing surface for the Navigator module: set a rider handle, then host a
/// room or join one with a 6-character code.
class RoomLobby extends ConsumerStatefulWidget {
  const RoomLobby({super.key});

  @override
  ConsumerState<RoomLobby> createState() => _RoomLobbyState();
}

class _RoomLobbyState extends ConsumerState<RoomLobby> {
  final _riderController = TextEditingController();
  final _roomController = TextEditingController();
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final saved = ref.read(appPreferencesProvider).riderName.trim();
    _riderController.text = saved.isEmpty ? _suggestHandle() : saved;
  }

  String _suggestHandle() => 'Rider ${100 + Random().nextInt(900)}';

  @override
  void dispose() {
    _riderController.dispose();
    _roomController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _rememberRider() {
    final name = _riderController.text.trim();
    if (name.isEmpty) return;
    final prefs = ref.read(appPreferencesProvider);
    if (prefs.riderName != name) unawaited(prefs.setRiderName(name));
  }

  Future<void> _createRoom() async {
    FocusScope.of(context).unfocus();
    _rememberRider();
    await ref
        .read(rideSessionProvider.notifier)
        .createRoom(
          roomName: _roomController.text,
          riderName: _riderController.text,
        );
  }

  Future<void> _joinRoom() async {
    FocusScope.of(context).unfocus();
    _rememberRider();
    await ref
        .read(rideSessionProvider.notifier)
        .joinRoom(code: _codeController.text, riderName: _riderController.text);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(rideSessionProvider);
    final busy = session.busy;

    return ParchmentScaffold(
      title: 'Navigator',
      subtitle: 'Lead the ride, together',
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
                          child: const CompassMark(size: 72),
                        ),
                        const SizedBox(height: 12),
                        const NavBadge(
                          label: 'Phase 2 · Live ride rooms',
                          color: NavColors.ochreDeep,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (session.notice != null) ...[
                    FadeSlideIn(
                      child: _MessageBanner(
                        message: session.notice!,
                        color: NavColors.forest,
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (session.error != null) ...[
                    FadeSlideIn(
                      child: _MessageBanner(
                        message: session.error!,
                        color: NavColors.rust,
                        icon: Icons.warning_amber_rounded,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: _LobbyCard(
                      icon: Icons.badge_outlined,
                      title: 'Who is riding',
                      subtitle: 'Shown to everyone in your room',
                      children: [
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: _LobbyCard(
                      icon: Icons.add_location_alt_outlined,
                      title: 'Lead a ride',
                      subtitle: 'Open a room and share the code',
                      children: [
                        TextField(
                          controller: _roomController,
                          enabled: !busy,
                          maxLength: 60,
                          textCapitalization: TextCapitalization.sentences,
                          style: NavTypography.bodyMedium,
                          decoration: _fieldDecoration(
                            label: 'Room name',
                            hint: 'e.g. Sunday coastal run',
                            icon: Icons.edit_location_alt_outlined,
                          ),
                          onChanged: (_) => ref
                              .read(rideSessionProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: 10),
                        NavButton(
                          label: 'Create room',
                          icon: Icons.add_location_alt_outlined,
                          onPressed: busy ? null : _createRoom,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 180),
                    child: _LobbyCard(
                      icon: Icons.login,
                      title: 'Join a ride',
                      subtitle: 'Use the code your host shared',
                      children: [
                        TextField(
                          controller: _codeController,
                          enabled: !busy,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          textCapitalization: TextCapitalization.characters,
                          autocorrect: false,
                          enableSuggestions: false,
                          style: NavTypography.displaySmall.copyWith(
                            letterSpacing: 8,
                            fontSize: 26,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp('[A-Za-z0-9]'),
                            ),
                            _UpperCaseFormatter(),
                          ],
                          decoration: _fieldDecoration(
                            label: 'Room code',
                            hint: 'ABC123',
                          ),
                          onSubmitted: (_) {
                            if (!busy) _joinRoom();
                          },
                          onChanged: (_) => ref
                              .read(rideSessionProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: 10),
                        NavButton(
                          label: 'Join ride',
                          icon: Icons.login,
                          variant: NavButtonVariant.outlined,
                          onPressed: busy ? null : _joinRoom,
                        ),
                      ],
                    ),
                  ),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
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
                            'Connecting to the ride server…',
                            style: NavTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Text(
                      'Ride rooms broadcast live rider positions while the app '
                      'stays open. QR joining arrives in Phase 3.',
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
    prefixIcon:
        icon == null ? null : Icon(icon, color: NavColors.sepiaInkSoft),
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

class _LobbyCard extends StatelessWidget {
  const _LobbyCard({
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

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({
    required this.message,
    required this.color,
    required this.icon,
  });

  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 1.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: NavTypography.bodySmall.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) return newValue;
    return TextEditingValue(
      text: upper,
      selection: TextSelection.collapsed(offset: upper.length),
      composing: TextRange.empty,
    );
  }
}
