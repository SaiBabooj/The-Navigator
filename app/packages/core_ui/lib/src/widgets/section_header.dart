import 'package:material_ui/material_ui.dart';

import '../typography.dart';
import 'engraved_divider.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.caption});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title.toUpperCase(),
          style: NavTypography.accentTitle,
          textAlign: TextAlign.center,
        ),
        if (caption != null) ...[
          const SizedBox(height: 4),
          Text(
            caption!.toUpperCase(),
            style: NavTypography.caption,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 10),
        const EngravedDivider(width: 180),
      ],
    );
  }
}
