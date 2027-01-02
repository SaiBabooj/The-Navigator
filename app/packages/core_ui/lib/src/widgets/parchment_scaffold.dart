import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../sound.dart';
import '../typography.dart';
import 'engraved_divider.dart';
import 'parchment_backdrop.dart';

/// Parchment page background with an aged gradient, fibre grain, an optional
/// title band and an ornamental rule.
class ParchmentScaffold extends StatelessWidget {
  const ParchmentScaffold({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.showBack = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return ParchmentBackground(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 6),
                child: Row(
                  children: [
                    if (showBack)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: PressableIcon(
                          icon: Icons.arrow_back,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title!.toUpperCase(),
                            style: Theme.of(context).textTheme.displayMedium,
                          ),
                          if (subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Text(
                                subtitle!.toUpperCase(),
                                style: NavTypography.accentLabel.copyWith(
                                  fontSize: 11,
                                  color: NavColors.sepiaInkSoft,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
            if (title != null)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: EngravedDivider(width: double.infinity),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Rounded square icon button used for page chrome (back, close, delete).
class PressableIcon extends StatelessWidget {
  const PressableIcon({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color = NavColors.sepiaInk,
    this.background = NavColors.inkLine,
    this.size = 22,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.25), width: 1.1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed == null
            ? null
            : () {
                playNavCue(context, NavCue.tap);
                onPressed!();
              },
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, size: size, color: color),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
