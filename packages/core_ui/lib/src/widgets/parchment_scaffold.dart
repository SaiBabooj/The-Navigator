import 'package:material_ui/material_ui.dart';

import '../colors.dart';

/// Parchment page background with a soft aged gradient and optional title band.
class ParchmentScaffold extends StatelessWidget {
  const ParchmentScaffold({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.showBack = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.2, -0.5),
          radius: 1.4,
          colors: [NavColors.parchmentLight, NavColors.parchment, NavColors.parchmentDark],
          stops: [0.0, 0.62, 1.0],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    if (showBack)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back, color: NavColors.sepiaInk),
                          tooltip: 'Back',
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title!.toUpperCase(),
                            style: Theme.of(context).textTheme.displayMedium,
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!.toUpperCase(),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
            if (title != null)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Divider(color: NavColors.inkLineStrong),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
