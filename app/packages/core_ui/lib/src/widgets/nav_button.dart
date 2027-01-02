import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../motion.dart';
import '../typography.dart';

enum NavButtonVariant { primary, outlined, ghost }

/// Tactile map-style button. Large tap targets, springy press feedback,
/// uppercase Rajdhani labels.
class NavButton extends StatelessWidget {
  const NavButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = NavButtonVariant.primary,
    this.expanded = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final NavButtonVariant variant;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final isPrimary = variant == NavButtonVariant.primary;
    final isOutlined = variant == NavButtonVariant.outlined;
    final fg = isPrimary ? NavColors.parchmentLight : NavColors.sepiaInk;

    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: fg),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label.toUpperCase(),
                style: NavTypography.labelLarge
                    .copyWith(color: fg, letterSpacing: 1.3),
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    );

    final BoxDecoration decoration;
    if (isPrimary) {
      decoration = BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5A4227), NavColors.sepiaInk, Color(0xFF3A2A18)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2E2114), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D4A3620),
            offset: Offset(0, 5),
            blurRadius: 14,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Color(0x664A3620),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      );
    } else if (isOutlined) {
      decoration = BoxDecoration(
        color: NavColors.parchmentLight.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NavColors.sepiaInk, width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x334A3620),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      );
    } else {
      decoration = BoxDecoration(
        color: NavColors.inkLine,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NavColors.inkLineStrong, width: 1.2),
      );
    }

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: PressScale(
        enabled: onPressed != null,
        child: AnimatedOpacity(
          duration: NavMotion.fast,
          opacity: onPressed == null ? 0.45 : 1,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                decoration: decoration,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
