import 'package:material_ui/material_ui.dart';

/// How much desert motion the UI plays.
enum NavSandLevel { full, subtle, off }

/// User-controlled visual effects. Lives at the app root so every screen
/// can honour the same settings.
class NavFx {
  const NavFx({
    this.sand = NavSandLevel.full,
    this.sandstorms = true,
  });

  final NavSandLevel sand;

  /// Sandstorm sweeps across key transitions (refresh, joining, finishing onboarding).
  final bool sandstorms;

  bool get ambientEnabled => sand != NavSandLevel.off;
  bool get dimmed => sand == NavSandLevel.subtle;

  NavFx copyWith({
    NavSandLevel? sand,
    bool? sandstorms,
  }) {
    return NavFx(
      sand: sand ?? this.sand,
      sandstorms: sandstorms ?? this.sandstorms,
    );
  }
}

/// Provides [NavFx] to the widget tree.
class NavFxScope extends InheritedWidget {
  const NavFxScope({super.key, required this.fx, required super.child});

  final NavFx fx;

  static NavFx of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<NavFxScope>()?.fx ??
        const NavFx();
  }

  /// Reads the current effects without subscribing to changes (for callbacks).
  static NavFx read(BuildContext context) {
    return context.getInheritedWidgetOfExactType<NavFxScope>()?.fx ??
        const NavFx();
  }

  @override
  bool updateShouldNotify(NavFxScope oldWidget) {
    return oldWidget.fx.sand != fx.sand ||
        oldWidget.fx.sandstorms != fx.sandstorms;
  }
}
