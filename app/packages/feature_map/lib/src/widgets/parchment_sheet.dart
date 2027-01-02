import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a parchment-styled modal sheet that respects the keyboard and
/// stays comfortably readable on tablets and in landscape.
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
          constraints: BoxConstraints(maxHeight: media.size.height * 0.86),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ParchmentSheetFrame(child: builder(sheetContext)),
            ),
          ),
        ),
      );
    },
  );
}

class ParchmentSheetFrame extends StatelessWidget {
  const ParchmentSheetFrame({super.key, required this.child});

  final Widget child;

  static const _radius = BorderRadius.vertical(top: Radius.circular(26));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: _radius,
        border: Border(
          top: BorderSide(color: NavColors.sepiaInk, width: 1.6),
          left: BorderSide(color: NavColors.sepiaInk, width: 1.2),
          right: BorderSide(color: NavColors.sepiaInk, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(color: Color(0x524A3620), offset: Offset(0, -8), blurRadius: 26, spreadRadius: -4),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: ParchmentBackground(
          showVignette: false,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: NavColors.sepiaInkFaint.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Flexible(child: child),
              ],
            ),
          ),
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
          padding: const EdgeInsets.fromLTRB(20, 4, 14, 10),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 34,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: NavColors.rust,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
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
              if (showClose) ...[
                if (trailing != null) const SizedBox(width: 4),
                PressableIcon(
                  icon: Icons.close,
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).maybePop(),
                  size: 20,
                ),
              ],
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: EngravedDivider(width: double.infinity),
        ),
      ],
    );
  }
}
