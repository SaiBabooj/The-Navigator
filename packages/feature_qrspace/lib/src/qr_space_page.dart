import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// QR Space module entry point. Phase 0 static mock; scanning lands in Phase 3.
class QrSpacePage extends StatelessWidget {
  const QrSpacePage({super.key});

  static const _capabilities = [
    (Icons.qr_code_scanner, 'Scan a Navigator QR to join instantly'),
    (Icons.pin_outlined, 'Or type the room code by hand'),
    (Icons.link, 'Deep links drop you straight into the room'),
  ];

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'QR Space',
      subtitle: 'Join a ride in one scan',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Center(
            child: Icon(Icons.qr_code_2, size: 110, color: NavColors.sepiaInk),
          ),
          const SizedBox(height: 12),
          const Center(
            child: NavBadge(label: 'Ships in Phase 3', color: NavColors.ochreDeep),
          ),
          const SizedBox(height: 20),
          OrnamentalFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Scan & Ride', style: NavTypography.displaySmall),
                const SizedBox(height: 6),
                const Text(
                  'Got a room code or a QR from the ride host? '
                  'You are two taps from joining the convoy.',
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
