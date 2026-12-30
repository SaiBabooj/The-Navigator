import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Request module entry point. Phase 0 static mock; discovery lands in Phase 4.
class RequestPage extends StatelessWidget {
  const RequestPage({super.key});

  static const _capabilities = [
    (Icons.travel_explore, 'See riders and groups travelling near you'),
    (Icons.visibility_outlined, 'Share your presence only when you choose'),
    (Icons.chat_bubble_outline, 'Message a fellow rider who is open to it'),
    (Icons.mic_none, 'Send a voice note when typing is not an option'),
    (Icons.shield_outlined, 'Block and report built in from day one'),
  ];

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'Request',
      subtitle: 'Riders near you',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Center(
            child: Icon(Icons.cell_tower, size: 110, color: NavColors.sepiaInk),
          ),
          const SizedBox(height: 12),
          const Center(
            child: NavBadge(label: 'Ships in Phase 4', color: NavColors.ochreDeep),
          ),
          const SizedBox(height: 20),
          OrnamentalFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Reach Fellow Riders', style: NavTypography.displaySmall),
                const SizedBox(height: 6),
                const Text(
                  'Out on the road and need a hand or some company? '
                  'Find riders nearby who chose to be visible.',
                  style: NavTypography.bodyMedium,
                ),
                const SizedBox(height: 16),
                const EngravedDivider(width: double.infinity),
                const SizedBox(height: 16),
                for (final (icon, label) in _capabilities)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(icon, size: 24, color: NavColors.sepiaInkSoft),
                        const SizedBox(width: 14),
                        Expanded(child: Text(label, style: NavTypography.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
