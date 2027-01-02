import 'dart:async';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/audio_controller.dart';
import '../ride_history_format.dart';
import '../services/system_permissions.dart';
import '../update/update_service.dart';
import 'app_settings.dart';

/// Control room for the rider: graphics & motion, system permissions, the
/// local ride logbook and rider profile.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  final _nameController = TextEditingController();
  Map<AppPermission, PermissionState> _permissions = {
    AppPermission.location: PermissionState.unknown,
    AppPermission.camera: PermissionState.unknown,
  };
  bool _permissionsLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final saved = ref.read(riderNameProvider);
    _nameController.text = saved.isEmpty ? _suggestHandle() : saved;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_refreshPermissions());
    });
  }

  String _suggestHandle() => 'Rider ${100 + DateTime.now().millisecond % 900}';

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshPermissions());
  }

  Future<void> _refreshPermissions() async {
    final location = await SystemPermissions.status(AppPermission.location);
    final camera = await SystemPermissions.status(AppPermission.camera);
    if (!mounted) return;
    setState(() {
      _permissions = {
        AppPermission.location: location,
        AppPermission.camera: camera,
      };
      _permissionsLoaded = true;
    });
  }

  Future<void> _allow(AppPermission permission) async {
    unawaited(HapticFeedback.selectionClick());
    final result = await SystemPermissions.request(permission);
    if (!mounted) return;
    setState(() {
      _permissions = {..._permissions, permission: result};
    });
    if (result != PermissionState.granted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Not granted — you can enable it in system settings'),
          ),
        );
    }
  }

  Future<void> _openSystemSettings() async {
    unawaited(HapticFeedback.selectionClick());
    await SystemPermissions.openSettings();
  }

  Future<void> _saveRiderName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Enter a rider name')));
      return;
    }
    FocusScope.of(context).unfocus();
    await ref.read(riderNameProvider.notifier).save(name);
    if (!mounted) return;
    unawaited(HapticFeedback.lightImpact());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Rider name saved')));
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: NavColors.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.3),
        ),
        title: const Text(
          'Clear ride history?',
          style: NavTypography.displaySmall,
        ),
        content: const Text(
          'This removes every logged ride from this device.',
          style: NavTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () {
              playNavCue(dialogContext, NavCue.tap);
              Navigator.of(dialogContext).pop(false);
            },
            child: Text(
              'CANCEL',
              style: NavTypography.caption.copyWith(
                color: NavColors.sepiaInkSoft,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              playNavCue(dialogContext, NavCue.tap);
              Navigator.of(dialogContext).pop(true);
            },
            child: Text(
              'CLEAR',
              style: NavTypography.caption.copyWith(
                color: NavColors.rust,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(rideHistoryProvider.notifier).clear();
    if (!mounted) return;
    unawaited(HapticFeedback.lightImpact());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Ride history cleared')));
  }

  Future<void> _replayWelcome() async {
    unawaited(HapticFeedback.selectionClick());
    await ref.read(appPreferencesProvider).resetOnboarding();
    if (mounted) context.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final fx = ref.watch(navFxProvider);
    final audio = ref.watch(audioControllerProvider);
    final history = ref.watch(rideHistoryProvider);
    final session = ref.watch(rideSessionProvider);

    return Scaffold(
      backgroundColor: NavColors.parchment,
      body: ParchmentScaffold(
        title: 'Settings',
        subtitle: 'Graphics, permissions & history',
        showBack: true,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      child: _SettingsSection(
                        title: 'Graphics & motion',
                        caption: 'How much the desert moves',
                        children: [
                          _SandPicker(
                            value: fx.sand,
                            onChanged: (level) {
                              HapticFeedback.selectionClick();
                              ref.read(navFxProvider.notifier).setSand(level);
                            },
                          ),
                          const _SettingsDivider(),
                          _ToggleRow(
                            icon: Icons.air,
                            title: 'Sandstorm transitions',
                            subtitle: 'Wind sweeps across key moments',
                            value: fx.sandstorms,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              playNavCue(context, NavCue.tap);
                              ref
                                  .read(navFxProvider.notifier)
                                  .setSandstorms(value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 60),
                      child: _SettingsSection(
                        title: 'Sound & music',
                        caption: 'A quiet score for the open road',
                        children: [
                          _ToggleRow(
                            icon: Icons.music_note_outlined,
                            title: 'Music',
                            subtitle: 'Soft desert loops that never shout',
                            value: audio.musicEnabled,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              playNavCue(context, NavCue.tap);
                              ref
                                  .read(audioControllerProvider.notifier)
                                  .setMusicEnabled(value);
                            },
                          ),
                          const _SettingsDivider(),
                          _TrackPicker(
                            value: audio.track,
                            onChanged: (track) {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(audioControllerProvider.notifier)
                                  .setTrack(track);
                            },
                          ),
                          const _SettingsDivider(),
                          _VolumeRow(
                            icon: Icons.volume_up_outlined,
                            title: 'Music volume',
                            value: audio.musicVolume,
                            onChanged: (value) => ref
                                .read(audioControllerProvider.notifier)
                                .setMusicVolume(value),
                          ),
                          const _SettingsDivider(),
                          _ToggleRow(
                            icon: Icons.touch_app_outlined,
                            title: 'Sounds',
                            subtitle: 'Gentle taps and a soft sandstorm whoosh',
                            value: audio.soundsEnabled,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(audioControllerProvider.notifier)
                                  .setSoundsEnabled(value);
                              if (value) playNavCue(context, NavCue.tap);
                            },
                          ),
                          const _SettingsDivider(),
                          _VolumeRow(
                            icon: Icons.graphic_eq,
                            title: 'Sound effects volume',
                            value: audio.sfxVolume,
                            onChanged: (value) => ref
                                .read(audioControllerProvider.notifier)
                                .setSfxVolume(value),
                            onChangeEnd: (_) =>
                                playNavCue(context, NavCue.tap),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: _SettingsSection(
                        title: 'Permissions',
                        caption: 'What the road asks of you',
                        children: [
                          _PermissionRow(
                            icon: Icons.my_location,
                            title: 'Location',
                            subtitle:
                                'Powers the live ride map and shared positions',
                            state: _permissions[AppPermission.location]!,
                            busy: !_permissionsLoaded,
                            onAllow: () => _allow(AppPermission.location),
                            onOpenSettings: _openSystemSettings,
                          ),
                          const _SettingsDivider(),
                          _PermissionRow(
                            icon: Icons.photo_camera_outlined,
                            title: 'Camera',
                            subtitle: 'Scans ride QRs in QR Space',
                            state: _permissions[AppPermission.camera]!,
                            busy: !_permissionsLoaded,
                            onAllow: () => _allow(AppPermission.camera),
                            onOpenSettings: _openSystemSettings,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Permissions are only requested when you tap Allow.',
                            style: NavTypography.caption.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 180),
                      child: _SettingsSection(
                        title: 'Ride history',
                        caption: 'Recent rooms on this device',
                        children: [
                          if (history.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                'No rides logged yet — lead or join a ride and '
                                'it appears here.',
                                style: NavTypography.bodySmall.copyWith(
                                  fontSize: 14.5,
                                ),
                              ),
                            )
                          else ...[
                            for (var i = 0; i < history.length; i++) ...[
                              if (i > 0) const _SettingsDivider(),
                              _HistoryRow(
                                entry: history[i],
                                live: session.inRoom &&
                                    session.room?.code == history[i].code,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  context.push('/join/${history[i].code}');
                                },
                              ),
                            ],
                            const _SettingsDivider(),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _SmallAction(
                                label: 'Clear history',
                                icon: Icons.delete_outline,
                                onPressed: _clearHistory,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 240),
                      child: _SettingsSection(
                        title: 'Rider & app',
                        caption: 'Who you are on the road',
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _nameController,
                                  maxLength: 24,
                                  textCapitalization: TextCapitalization.words,
                                  style: NavTypography.bodyMedium,
                                  decoration: InputDecoration(
                                    labelText: 'Rider name',
                                    labelStyle: NavTypography.caption,
                                    counterText: '',
                                    prefixIcon: const Icon(
                                      Icons.person_outline,
                                      color: NavColors.sepiaInkSoft,
                                    ),
                                    filled: true,
                                    fillColor: NavColors.parchment
                                        .withValues(alpha: 0.8),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 14,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: NavColors.inkLineStrong,
                                        width: 1.3,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: NavColors.sepiaInk,
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                  onSubmitted: (_) => _saveRiderName(),
                                ),
                              ),
                              const SizedBox(width: 10),
                              NavButton(
                                label: 'Save',
                                icon: Icons.check,
                                expanded: false,
                                onPressed: _saveRiderName,
                              ),
                            ],
                          ),
                          const _SettingsDivider(),
                          _ActionRow(
                            icon: Icons.replay,
                            title: 'Replay welcome',
                            subtitle: 'Show the intro walkthrough again',
                            onTap: _replayWelcome,
                          ),
                          const _SettingsDivider(),
                          Row(
                            children: [
                              const CompassMark(
                                size: 32,
                                color: NavColors.sepiaInkSoft,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'THE NAVIGATOR',
                                      style: NavTypography.labelMedium.copyWith(
                                        fontSize: 15,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                    Text(
                                      'v$appVersionName · Charts for the open '
                                      'road',
                                      style: NavTypography.caption.copyWith(
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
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

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.caption,
    required this.children,
  });

  final String title;
  final String caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: NavTypography.accentTitle.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 2),
              Text(
                caption.toUpperCase(),
                style: NavTypography.caption.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [NavColors.parchmentLight, NavColors.parchment],
            ),
            border: Border.all(color: NavColors.sepiaInk, width: 1.3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E3C2A18),
                offset: Offset(0, 4),
                blurRadius: 12,
                spreadRadius: -4,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 12),
      color: NavColors.inkLine,
    );
  }
}

class _SandPicker extends StatelessWidget {
  const _SandPicker({required this.value, required this.onChanged});

  final NavSandLevel value;
  final ValueChanged<NavSandLevel> onChanged;

  static const _options = [
    (
      NavSandLevel.full,
      'Full',
      'Living dunes, drifting sand and wind streaks.',
    ),
    (NavSandLevel.subtle, 'Subtle', 'Calmer motion with lighter sand.'),
    (NavSandLevel.off, 'Off', 'Still parchment — easiest on the battery.'),
  ];

  @override
  Widget build(BuildContext context) {
    final description = _options.firstWhere((o) => o.$1 == value).$3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SAND EFFECTS',
          style: NavTypography.labelMedium.copyWith(
            fontSize: 14,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: NavColors.sepiaInk.withValues(alpha: 0.06),
            border: Border.all(color: NavColors.inkLineStrong, width: 1.1),
          ),
          child: Row(
            children: [
              for (final option in _options)
                Expanded(
                  child: _SegmentOption(
                    label: option.$2,
                    selected: option.$1 == value,
                    onTap: () => onChanged(option.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Text(
          description,
          style: NavTypography.bodySmall.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _TrackPicker extends StatelessWidget {
  const _TrackPicker({required this.value, required this.onChanged});

  final NavMusicTrack value;
  final ValueChanged<NavMusicTrack> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AMBIENT TRACK',
          style: NavTypography.labelMedium.copyWith(
            fontSize: 14,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: NavColors.sepiaInk.withValues(alpha: 0.06),
            border: Border.all(color: NavColors.inkLineStrong, width: 1.1),
          ),
          child: Row(
            children: [
              for (final track in NavMusicTrack.values)
                Expanded(
                  child: _SegmentOption(
                    label: track.title,
                    selected: track == value,
                    onTap: () => onChanged(track),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Text(
          value.subtitle,
          style: NavTypography.bodySmall.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.96,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: NavMotion.medium,
            curve: NavMotion.enter,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [NavColors.spice, NavColors.spiceDeep],
                    )
                  : null,
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: Color(0x40C25A24),
                        offset: Offset(0, 3),
                        blurRadius: 8,
                        spreadRadius: -2,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label.toUpperCase(),
                style: NavTypography.labelMedium.copyWith(
                  fontSize: 14,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? NavColors.parchmentLight
                      : NavColors.sepiaInkSoft,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  final IconData icon;
  final String title;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final percent = '${(clamped * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _IconDisc(icon: icon, color: NavColors.ochreDeep),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: NavTypography.labelMedium.copyWith(
                  fontSize: 15,
                  letterSpacing: 0.9,
                ),
              ),
            ),
            Text(
              percent,
              style: NavTypography.caption.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: NavColors.sepiaInkSoft,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: NavColors.spice,
            inactiveTrackColor: NavColors.inkLineStrong,
            thumbColor: NavColors.spiceDeep,
            overlayColor: NavColors.spice.withValues(alpha: 0.14),
          ),
          child: Slider(
            value: clamped,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
            semanticFormatterCallback: (v) => '${(v * 100).round()}%',
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconDisc(icon: icon, color: NavColors.ochreDeep),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: NavTypography.labelMedium.copyWith(
                  fontSize: 15,
                  letterSpacing: 0.9,
                ),
              ),
              Text(
                subtitle,
                style: NavTypography.bodySmall.copyWith(fontSize: 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.state,
    required this.busy,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final PermissionState state;
  final bool busy;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      PermissionState.granted => ('Granted', NavColors.forest),
      PermissionState.denied => ('Not granted', NavColors.rust),
      PermissionState.unknown => busy
          ? ('Checking…', NavColors.ochreDeep)
          : ('Unavailable', NavColors.ochreDeep),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _IconDisc(icon: icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: NavTypography.labelMedium.copyWith(
                      fontSize: 15,
                      letterSpacing: 0.9,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: NavTypography.bodySmall.copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: color.withValues(alpha: 0.6),
                  width: 1,
                ),
                color: color.withValues(alpha: 0.12),
              ),
              child: Text(
                label.toUpperCase(),
                style: NavTypography.caption.copyWith(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (state != PermissionState.granted) ...[
              _SmallAction(
                label: 'Allow',
                icon: Icons.check_circle_outline,
                primary: true,
                onPressed: busy ? null : onAllow,
              ),
              const SizedBox(width: 8),
            ],
            _SmallAction(
              label: 'Settings',
              icon: Icons.open_in_new,
              onPressed: busy ? null : onOpenSettings,
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              _IconDisc(
                icon: entry.isHost ? Icons.flag_outlined : Icons.two_wheeler,
                color: accent,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.roomName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NavTypography.labelMedium.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.code} · ${formatRideWhen(entry.startedAt)} · '
                      '${entry.isHost ? 'HOST' : 'RIDER'}'
                      '${live ? ' · LIVE' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NavTypography.caption.copyWith(
                        fontSize: 12.5,
                        color: NavColors.sepiaInkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: NavColors.sepiaInkFaint),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.98,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            _IconDisc(icon: icon, color: NavColors.ochreDeep),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: NavTypography.labelMedium.copyWith(
                      fontSize: 15,
                      letterSpacing: 0.9,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: NavTypography.bodySmall.copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: NavColors.sepiaInkFaint),
          ],
        ),
      ),
    );
  }
}

class _IconDisc extends StatelessWidget {
  const _IconDisc({
    required this.icon,
    required this.color,
    this.size = 42,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? NavColors.parchmentLight : NavColors.sepiaInk;
    return PressScale(
      enabled: onPressed != null,
      scale: 0.95,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        child: AnimatedOpacity(
          duration: NavMotion.fast,
          opacity: onPressed == null ? 0.5 : 1,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(10),
              child: Ink(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: primary
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [NavColors.spice, NavColors.spiceDeep],
                        )
                      : null,
                  color: primary
                      ? null
                      : NavColors.parchmentLight.withValues(alpha: 0.7),
                  border: Border.all(
                    color: primary ? NavColors.spiceDeep : NavColors.sepiaInk,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: fg),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      label.toUpperCase(),
                      style: NavTypography.caption.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: 1.1,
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
