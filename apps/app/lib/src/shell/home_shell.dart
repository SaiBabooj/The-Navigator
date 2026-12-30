import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Root shell with the four module tabs. Each module stays independently routed.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (label: 'Map', icon: Icons.map_outlined, activeIcon: Icons.map),
    (label: 'Navigator', icon: Icons.explore_outlined, activeIcon: Icons.explore),
    (label: 'QR Space', icon: Icons.qr_code_2_outlined, activeIcon: Icons.qr_code_2),
    (label: 'Request', icon: Icons.people_alt_outlined, activeIcon: Icons.people_alt),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _ParchmentNavBar(
        currentIndex: navigationShell.currentIndex,
        destinations: _destinations,
        onSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class _ParchmentNavBar extends StatelessWidget {
  const _ParchmentNavBar({
    required this.currentIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int currentIndex;
  final List<({String label, IconData icon, IconData activeIcon})> destinations;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: NavColors.parchmentLight,
        border: Border(top: BorderSide(color: NavColors.sepiaInk, width: 1.6)),
        boxShadow: [
          BoxShadow(color: Color(0x1F4A3620), offset: Offset(0, -4), blurRadius: 12),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _NavTab(
                    destination: destinations[i],
                    selected: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({required this.destination, required this.selected, required this.onTap});

  final ({String label, IconData icon, IconData activeIcon}) destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? NavColors.sepiaInk : NavColors.sepiaInkFaint;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? NavColors.ochre.withValues(alpha: 0.35) : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
                border: selected
                    ? Border.all(color: NavColors.ochreDeep, width: 1)
                    : null,
              ),
              child: Icon(selected ? destination.activeIcon : destination.icon, size: 24, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              destination.label.toUpperCase(),
              style: NavTypography.caption.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
