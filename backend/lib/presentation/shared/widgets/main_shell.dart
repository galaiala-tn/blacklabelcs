import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';

/// Provider global du nombre de notifications non lues.
/// Remplace la logique par ton appel API / stream réel.
final notificationCountProvider = StateProvider<int>((ref) => 0);

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;

  static const _tabs = [
    (icon: Icons.home_rounded,           label: 'Home',          path: '/home'),
    (icon: Icons.confirmation_number,    label: 'Bookings',      path: '/reservations'),
    (icon: Icons.receipt_long_rounded,   label: 'Invoices',      path: '/invoices'),
    (icon: Icons.notifications_none_rounded, label: 'Alerts',    path: '/notifications'),
    (icon: Icons.person_outline_rounded,  label: 'Profile',      path: '/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: widget.child,
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildNavBar() {
    final notifCount = ref.watch(notificationCountProvider);

    return Container(
      decoration: const BoxDecoration(
        color: BLColors.blackCard,
        border: Border(top: BorderSide(color: BLColors.divider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: List.generate(_tabs.length, (i) {
            // Badge affiché uniquement sur l'onglet "Alerts" (index 3).
            final badgeCount = i == 3 ? notifCount : 0;

            return _TabItem(
              icon: _tabs[i].icon,
              activeIcon: i == 3 ? Icons.notifications_rounded : null,
              label: _tabs[i].label,
              selected: _selectedIndex == i,
              badgeCount: badgeCount,
              onTap: () {
                setState(() => _selectedIndex = i);
                context.go(_tabs[i].path);
              },
            );
          })),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _TabItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final displayIcon = selected ? (activeIcon ?? icon) : icon;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(displayIcon, color: selected ? BLColors.gold : BLColors.textMuted, size: 22),
              if (badgeCount > 0)
                Positioned(
                  right: -6,
                  top: -4,
                  child: _NotificationBadge(count: badgeCount),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w600,
              color: selected ? BLColors.gold : BLColors.textMuted,
            ),
          ),
        ]),
      ),
    );
  }
}

class _NotificationBadge extends StatelessWidget {
  final int count;
  const _NotificationBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final displayText = count > 99 ? '99+' : '$count';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: BLColors.blackCard, width: 1.5),
      ),
      child: Center(
        child: Text(
          displayText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}