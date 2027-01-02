import 'package:material_ui/material_ui.dart';

/// Short UI sound cues. The app decides how each one sounds.
enum NavCue { tap, sandstorm }

/// Optional sound hook so core widgets can play cues without depending on an
/// audio plugin. Installed at the app root.
class NavSoundScope extends InheritedWidget {
  const NavSoundScope({super.key, required this.onCue, required super.child});

  final ValueChanged<NavCue>? onCue;

  static NavSoundScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavSoundScope>();

  @override
  bool updateShouldNotify(NavSoundScope oldWidget) => oldWidget.onCue != onCue;
}

/// Plays a UI cue if the app installed a sound handler.
void playNavCue(BuildContext context, NavCue cue) {
  NavSoundScope.maybeOf(context)?.onCue?.call(cue);
}
