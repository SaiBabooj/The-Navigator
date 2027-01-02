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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: FadeSlideIn(
                      child: Container(
                        width: 136,
                        height: 136,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              NavColors.parchmentLight,
                              NavColors.parchment.withValues(alpha: 0.4),
                            ],
                          ),
                          border: Border.all(
                            color: NavColors.sepiaInkSoft,
                            width: 1.4,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x334A3620),
                              offset: Offset(0, 6),
                              blurRadius: 16,
                              spreadRadius: -4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.cell_tower,
                          size: 88,
                          color: NavColors.sepiaInk,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 70),
                      child: NavBadge(
                        label: 'Ships in Phase 4',
                        color: NavColors.ochreDeep,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: OrnamentalFrame(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Reach Fellow Riders',
                            style: NavTypography.displaySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Out on the road and need a hand or some company? '
                            'Find riders nearby who chose to be visible.',
                            style: NavTypography.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          const EngravedDivider(width: double.infinity),
                          const SizedBox(height: 14),
                          for (var i = 0; i < _capabilities.length; i++)
                            FadeSlideIn(
                              delay: Duration(milliseconds: 200 + 60 * i),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _CapabilityRow(
                                  icon: _capabilities[i].$1,
                                  label: _capabilities[i].$2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: NavColors.sepiaInk.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NavColors.inkLine, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.rust.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 19, color: NavColors.rust),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: NavTypography.bodyMedium)),
        ],
      ),
    );
  }
}
