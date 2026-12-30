import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../typography.dart';

/// Small status tag, e.g. "PHASE 1" or "LIVE".
class NavBadge extends StatelessWidget {
  const NavBadge({super.key, required this.label, this.color = NavColors.ochreDeep});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.2),
        borderRadius: BorderRadius.circular(2),
        color: color.withValues(alpha: 0.12),
      ),
      child: Text(
        label.toUpperCase(),
        style: NavTypography.caption.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
