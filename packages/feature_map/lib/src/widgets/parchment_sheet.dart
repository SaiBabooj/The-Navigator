import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a parchment-styled modal sheet that respects the keyboard.
Future<T?> showParchmentSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x804A3620),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
          child: ParchmentSheetFrame(child: builder(sheetContext)),
        ),
      );
    },
  );
}

class ParchmentSheetFrame extends StatelessWidget {
  const ParchmentSheetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: NavColors.parchmentLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(
          top: BorderSide(color: NavColors.sepiaInk, width: 1.6),
          left: BorderSide(color: NavColors.sepiaInk, width: 1.2),
          right: BorderSide(color: NavColors.sepiaInk, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(color: Color(0x404A3620), offset: Offset(0, -6), blurRadius: 18),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: NavColors.sepiaInkFaint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

class ParchmentSheetHeader extends StatelessWidget {
  const ParchmentSheetHeader({
    super.key,
    required this.title,
    this.caption,
    this.trailing,
    this.showClose = true,
  });

  final String title;
  final String? caption;
  final Widget? trailing;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.toUpperCase(), style: NavTypography.accentTitle),
                    if (caption != null) ...[
                      const SizedBox(height: 2),
                      Text(caption!, style: NavTypography.caption),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (showClose)
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close, color: NavColors.sepiaInk),
                ),
            ],
          ),
        ),
        const Divider(color: NavColors.inkLineStrong, height: 1),
      ],
    );
  }
}
