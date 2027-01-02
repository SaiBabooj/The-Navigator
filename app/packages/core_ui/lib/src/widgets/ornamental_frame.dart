import 'package:material_ui/material_ui.dart';

import '../colors.dart';

/// Double-ruled antique frame around content blocks.
class OrnamentalFrame extends StatelessWidget {
  const OrnamentalFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.background = NavColors.parchmentLight,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NavColors.sepiaInk, width: 1.5),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            background,
            Color.lerp(background, NavColors.parchment, 0.65)!,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E4A3620),
            offset: Offset(0, 6),
            blurRadius: 16,
            spreadRadius: -5,
          ),
          BoxShadow(
            color: Color(0x334A3620),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: NavColors.inkLineStrong, width: 1),
          borderRadius: BorderRadius.circular(7),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}
