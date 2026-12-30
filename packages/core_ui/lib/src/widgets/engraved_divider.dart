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
      height: 14,
      child: Row(
        children: [
          const Expanded(child: _FadingRule(fadeLeft: true)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 8,
                height: 8,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: NavColors.sepiaInk, width: 1.5),
                  color: NavColors.parchmentLight.withValues(alpha: 0.5),
                ),
                child: Container(
                  width: 2,
                  height: 2,
                  decoration: const BoxDecoration(
                    color: NavColors.sepiaInkSoft,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          const Expanded(child: _FadingRule(fadeLeft: false)),
        ],
      ),
    );
  }
}

class _FadingRule extends StatelessWidget {
  const _FadingRule({required this.fadeLeft});

  final bool fadeLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1.2,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: fadeLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: fadeLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: const [Color(0x004A3620), NavColors.sepiaInkSoft],
        ),
      ),
    );
  }
}
