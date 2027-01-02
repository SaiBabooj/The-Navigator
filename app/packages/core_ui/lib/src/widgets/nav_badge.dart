import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../typography.dart';

/// Small status tag, e.g. "PHASE 1" or "LIVE".
class NavBadge extends StatelessWidget {
  const NavBadge({
    super.key,
    required this.label,
    this.color = NavColors.ochreDeep,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.8), width: 1.1),
        borderRadius: BorderRadius.circular(30),
        color: color.withValues(alpha: 0.12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            label.toUpperCase(),
            style: NavTypography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
