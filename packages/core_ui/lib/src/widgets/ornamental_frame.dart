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
        color: background,
        border: Border.all(color: NavColors.sepiaInk, width: 1.6),
        boxShadow: const [
          BoxShadow(color: Color(0x1F4A3620), offset: Offset(0, 4), blurRadius: 10),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: NavColors.inkLineStrong, width: 1),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}
