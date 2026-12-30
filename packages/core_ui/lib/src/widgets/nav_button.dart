import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../typography.dart';

enum NavButtonVariant { primary, outlined, ghost }

/// Tactile map-style button. Large tap targets, uppercase Rajdhani labels.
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
    final fg = isPrimary ? NavColors.parchmentLight : NavColors.sepiaInk;

    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: fg),
            const SizedBox(width: 10),
          ],
          Text(label.toUpperCase(), style: NavTypography.labelLarge.copyWith(color: fg)),
        ],
      ),
    );

    final decoration = BoxDecoration(
      color: isPrimary
          ? NavColors.sepiaInk
          : variant == NavButtonVariant.outlined
              ? Colors.transparent
              : NavColors.inkLine,
      borderRadius: BorderRadius.circular(4),
      border: isPrimary ? null : Border.all(color: NavColors.sepiaInk, width: 1.6),
      boxShadow: isPrimary
          ? const [
              BoxShadow(color: Color(0x334A3620), offset: Offset(0, 3), blurRadius: 0),
            ]
          : null,
    );

    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(4),
          child: Ink(
            decoration: decoration,
            child: Opacity(opacity: onPressed == null ? 0.45 : 1, child: child),
          ),
        ),
      ),
    );
  }
}
