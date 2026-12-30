import 'package:material_ui/material_ui.dart';

import '../colors.dart';

/// Ornamental rule with a centered diamond, echoing engraved map borders.
class EngravedDivider extends StatelessWidget {
  const EngravedDivider({super.key, this.width = 160});

  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
        children: [
          const Expanded(child: Divider(color: NavColors.inkLineStrong)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  border: Border.all(color: NavColors.sepiaInkSoft, width: 1.4),
                ),
              ),
            ),
          ),
          const Expanded(child: Divider(color: NavColors.inkLineStrong)),
        ],
      ),
    );
  }
}
