import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'sound.dart';

/// Shared motion durations and curves so every surface moves in one rhythm.
abstract final class NavMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve pop = Curves.easeOutBack;
}

/// Tactile scale feedback for anything tappable. Sits behind the actual
/// gesture handler (uses a raw [Listener]), so ripples and taps still work.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scale = 0.96,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  Offset? _downPosition;
  DateTime? _downAt;

  void _set(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _onDown(PointerDownEvent event) {
    _downPosition = event.position;
    _downAt = DateTime.now();
    _set(true);
  }

  void _onUp(PointerUpEvent event) {
    _set(false);
    final start = _downPosition;
    final at = _downAt;
    _downPosition = null;
    _downAt = null;
    if (!widget.enabled || start == null || at == null) return;
    // Only a stationary short press counts as a tap; scroll drags stay silent.
    if ((event.position - start).distance > 18) return;
    if (DateTime.now().difference(at) > const Duration(milliseconds: 700)) {
      return;
    }
    playNavCue(context, NavCue.tap);
  }

  void _onCancel(PointerCancelEvent event) {
    _downPosition = null;
    _downAt = null;
    _set(false);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Finite fade + rise entrance used to choreograph page content.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 320),
    this.rise = 0.05,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Vertical travel as a fraction of the child's height.
  final double rise;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(parent: _controller, curve: NavMotion.enter);
    _opacity = curved;
    _offset = Tween<Offset>(begin: Offset(0, widget.rise), end: Offset.zero)
        .animate(curved);
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
