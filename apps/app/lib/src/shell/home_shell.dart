import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Root shell: Home plus the four ride modules, order tuned to what a rider
/// reaches for first (where am I going → map → ride → scan → riders).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home),
    (label: 'Map', icon: Icons.map_outlined, activeIcon: Icons.map),
    (
      label: 'Ride',
      icon: Icons.two_wheeler_outlined,
      activeIcon: Icons.two_wheeler
    ),
    (label: 'Scan', icon: Icons.qr_code_scanner, activeIcon: Icons.qr_code_2),
    (
      label: 'Riders',
      icon: Icons.people_alt_outlined,
      activeIcon: Icons.people_alt
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NavColors.parchment,
      body: navigationShell,
      bottomNavigationBar: _ParchmentNavBar(
        currentIndex: navigationShell.currentIndex,
        destinations: _destinations,
        onSelected: (index) {
          HapticFeedback.selectionClick();
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPad = bottomInset > 0 ? bottomInset + 6 : 12.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomPad),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: NavColors.sepiaInk, width: 1.4),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [NavColors.parchmentLight, NavColors.parchment],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x403C2A18),
                  offset: Offset(0, 6),
                  blurRadius: 18,
                  spreadRadius: -6,
                ),
                BoxShadow(
                  color: Color(0x383C2A18),
                  offset: Offset(0, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            padding: const EdgeInsets.all(5),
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
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final ({String label, IconData icon, IconData activeIcon}) destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? NavColors.parchmentLight : NavColors.sepiaInkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: PressScale(
        scale: 0.95,
        child: AnimatedContainer(
          duration: NavMotion.medium,
          curve: NavMotion.enter,
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      NavColors.spice,
                      NavColors.spiceDeep,
                      Color(0xFF6A2A10),
                    ],
                  )
                : null,
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x4DC25A24),
                      offset: Offset(0, 3),
                      blurRadius: 9,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(17),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: NavMotion.medium,
                    switchInCurve: NavMotion.pop,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale:
                          Tween<double>(begin: 0.8, end: 1).animate(animation),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      selected ? destination.activeIcon : destination.icon,
                      key: ValueKey(selected),
                      size: 22,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: NavTypography.caption.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 10.5,
                      letterSpacing: 0.6,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
