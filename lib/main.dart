import 'package:cardea/ui/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/repositories/loyalty_card.repository.dart';
import 'data/repositories/shopping_item.repository.dart';
import 'data/services/database.service.dart';
import 'data/services/shared_prefs.service.dart';
import 'data/sync/invitation.dart';
import 'data/sync/sync_session.dart';
import 'data/sync/sync_store.dart';
import 'l10n/app_localizations.dart';
import 'ui/loyalty-card/loyalty_card.viewmodel.dart';
import 'ui/shopping-list/shopping_item.viewmodel.dart';
import 'ui/sync/sync_account.viewmodel.dart';
import 'ui/sync/sync_engine.dart';
import 'ui/sync/sync_join_page.dart';
import 'utils/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The app is designed for portrait only, whatever the system rotation setting.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await DatabaseService().init();
  final db = DatabaseService().database;
  final sharedPrefsService = SharedPreferencesService();
  final syncStore = SyncStore(db);
  final loyaltyCardRepository = LoyaltyCardRepository(
    sharedPrefsService,
    db,
    sync: syncStore,
  );
  final shoppingItemRepository = ShoppingItemRepository(
    db: db,
    sync: syncStore,
  );

  final cardViewModel = LoyaltyCardViewModel(repository: loyaltyCardRepository);
  final itemViewModel = ShoppingItemViewModel(
    repository: shoppingItemRepository,
  );
  final syncAccount = SyncAccountViewModel(
    store: SyncSessionStore(),
    onUnlinked: syncStore.clear,
  );
  final syncEngine = SyncEngine(
    account: syncAccount,
    store: syncStore,
    onDataChanged: () {
      cardViewModel.reload();
      itemViewModel.reload();
    },
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: cardViewModel),
        ChangeNotifierProvider.value(value: itemViewModel),
        ChangeNotifierProvider.value(value: syncAccount),
        ChangeNotifierProvider.value(value: syncEngine),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Registered before MaterialApp's own observer, so invitation links are
    // handled here instead of being pushed as named routes.
    WidgetsBinding.instance.addObserver(this);
    final initialLink = Invitation.tryParse(
      WidgetsBinding.instance.platformDispatcher.defaultRouteName,
    );
    if (initialLink != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(initialLink));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    final invitation = Invitation.tryParse(routeInformation.uri.toString());
    if (invitation == null) return Future.value(false);
    _open(invitation);
    return Future.value(true);
  }

  void _open(Invitation invitation) {
    final navigator = _navigatorKey.currentState;
    if (navigator != null) openInvitation(navigator, invitation);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    Widget home(BuildContext _) => const MyHomePage();

    return MaterialApp(
      navigatorKey: _navigatorKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: themeProvider.themeMode,
      routes: {Navigator.defaultRouteName: home},
      // Always start on a single home route. initState opens an invitation
      // on top without treating its URL as a named route.
      onGenerateInitialRoutes: (_) => [MaterialPageRoute<void>(builder: home)],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
