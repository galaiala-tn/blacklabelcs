// chauffeur_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';

class ChauffeurShell extends ConsumerStatefulWidget {
  final Widget child;
  const ChauffeurShell({super.key, required this.child});

  @override
  ConsumerState<ChauffeurShell> createState() => _ChauffeurShellState();
}

class _ChauffeurShellState extends ConsumerState<ChauffeurShell> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final tabs = [
      (icon: Icons.list_alt_rounded, label: strings.t('trips'), path: '/chauffeur/home'),
      (icon: Icons.account_balance_wallet_outlined, label: strings.t('earnings'), path: '/chauffeur/earnings'),
      (icon: Icons.person_outline_rounded, label: strings.t('profile'), path: '/chauffeur/profile'),
    ];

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
            child: Row(children: List.generate(tabs.length, (i) {
              final selected = _selected == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() => _selected = i);
                    context.go(tabs[i].path);
                  },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(tabs[i].icon, color: selected ? BLColors.gold : BLColors.textMuted, size: 22),
                    const SizedBox(height: 4),
                    Text(tabs[i].label, style: TextStyle(
                      fontFamily: 'Montserrat', fontSize: 10, fontWeight: FontWeight.w600,
                      color: selected ? BLColors.gold : BLColors.textMuted,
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