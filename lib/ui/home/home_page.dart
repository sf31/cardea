import 'package:cardea/data/services/shared_prefs.service.dart';
import 'package:cardea/ui/loyalty-card/widgets/loyalty_card_home.dart';
import 'package:cardea/ui/shopping-list/widgets/shopping_list.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../sync/sync_status.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int currentPageIndex = 0;
  final SharedPreferencesService _prefsService = SharedPreferencesService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (await _prefsService.earlyAccessAlertShown()) return;
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (context) => AlertDialog(
              title: Text(AppLocalizations.of(context)?.welcomeMsgTitle ?? ''),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppLocalizations.of(context)?.welcomeMsgBody ?? ''),
                  SizedBox(height: 16),
                  Text(AppLocalizations.of(context)?.welcomeMsgHint ?? ''),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    _prefsService.setEarlyAccessAlertShown();
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    AppLocalizations.of(context)?.welcomeMsgButton ?? '',
                  ),
                ),
              ],
            ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: <Widget>[LoyaltyCardHome(), ShoppingList()][currentPageIndex],
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SyncStatusStrip(),
          NavigationBar(
            onDestinationSelected: (int index) {
              setState(() {
                currentPageIndex = index;
              });
            },
            selectedIndex: currentPageIndex,
            // A stronger pill and a bold label make the current tab obvious.
            indicatorColor: colorScheme.primaryContainer,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.selected)
                      ? textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      )
                      : textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
            ),
            destinations: <Widget>[
              NavigationDestination(
                selectedIcon: Icon(
                  Icons.wallet,
                  color: colorScheme.onPrimaryContainer,
                ),
                icon: Icon(Icons.wallet_outlined),
                label: l10n?.bottomNavLoyaltyCards ?? '',
              ),
              NavigationDestination(
                selectedIcon: Icon(
                  Icons.shopping_basket,
                  color: colorScheme.onPrimaryContainer,
                ),
                icon: Icon(Icons.shopping_basket_outlined),
                label: l10n?.bottomNavShoppingList ?? '',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
