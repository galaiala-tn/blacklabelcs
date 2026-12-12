import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const _items = [
    (icon: Icons.dashboard_outlined, label: 'Dashboard',    path: '/admin/dashboard'),
    (icon: Icons.event_note_outlined, label: 'Reservations', path: '/admin/reservations'),
    (icon: Icons.people_outline,     label: 'Customers',    path: '/admin/customers'),
    (icon: Icons.badge_outlined,     label: 'Chauffeurs',   path: '/admin/chauffeurs'),
    (icon: Icons.directions_car_outlined, label: 'Vehicles', path: '/admin/vehicles'),
    (icon: Icons.payments_outlined,  label: 'Payments',     path: '/admin/payments'),
    (icon: Icons.receipt_long_outlined, label: 'Invoices',  path: '/admin/invoices'),
    (icon: Icons.local_offer_outlined, label: 'Promo codes', path: '/admin/promo-codes'),
  ];

  int _indexForLocation(String location) {
    final idx = _items.indexWhere((i) => location.startsWith(i.path));
    return idx == -1 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final selected = _indexForLocation(location);
    final isWide = MediaQuery.of(context).size.width >= 900;

    if (isWide) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Row(children: [
          Container(
            width: 240,
            color: BLColors.blackCard,
            child: SafeArea(
              child: Column(children: [
                const SizedBox(height: 24),
                Text('BLACKLABEL', style: const TextStyle(
                  fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w700,
                  color: BLColors.gold, letterSpacing: 3,
                )),
                Text('ADMIN', style: BLTextStyles.labelSmall.copyWith(letterSpacing: 3)),
                const SizedBox(height: 32),
                Expanded(
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (_, i) => _RailItem(
                      icon: _items[i].icon, label: _items[i].label,
                      selected: selected == i,
                      onTap: () => context.go(_items[i].path),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const VerticalDivider(width: 1, color: BLColors.divider),
          Expanded(child: widget.child),
        ]),
      );
    }

    // Narrow (mobile) admin — bottom nav with the top 4 sections, rest via dashboard links.
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: BLColors.blackCard,
          border: Border(top: BorderSide(color: BLColors.divider, width: 0.5)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: List.generate(4, (i) {
              final s = selected == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.go(_items[i].path),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(_items[i].icon, color: s ? BLColors.gold : BLColors.textMuted, size: 20),
                    const SizedBox(height: 4),
                    Text(_items[i].label, style: TextStyle(
                      fontFamily: 'Montserrat', fontSize: 9, fontWeight: FontWeight.w600,
                      color: s ? BLColors.gold : BLColors.textMuted,
                    )),
                  ]),
                ),
              );
            })),
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RailItem({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? BLColors.gold.withAlpha(25) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: selected ? BLColors.gold : BLColors.textSecondary),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(
            fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w600,
            color: selected ? BLColors.gold : BLColors.textSecondary,
          )),
        ]),
      ),
    );
  }
}
