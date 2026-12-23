import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'app_router.dart';
import 'data/supabase/backend_client.dart';
import 'data/supabase/supabase_config.dart';
import 'state/ai_settings_provider.dart';
import 'state/auth_provider.dart';
import 'ui/screens/my_groups_list_screen.dart';
import 'ui/screens/welcome_splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    final backend = SupabaseBackendClient(Supabase.instance.client);
    runApp(
      ProviderScope(
        overrides: buildSupabaseOverrides(backend),
        child: const SplitSplitApp(),
      ),
    );
  } else {
    runApp(
      const ProviderScope(
        child: SplitSplitApp(),
      ),
    );
  }
}

/// Root application widget for SplitSplit (RoomSplit).
class SplitSplitApp extends ConsumerStatefulWidget {
  const SplitSplitApp({super.key});

  @override
  ConsumerState<SplitSplitApp> createState() => _SplitSplitAppState();
}

class _SplitSplitAppState extends ConsumerState<SplitSplitApp> {
  final _routerRefresh = ValueNotifier<int>(0);
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final backendEnabled = ref.read(backendClientProvider) != null;
    _router = createAppRouter(
      initialLocation: backendEnabled
          ? MyGroupsListScreen.routePath
          : WelcomeSplashScreen.routePath,
      readAuth: () => ref.read(authProvider),
      refreshListenable: _routerRefresh,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _routerRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      _routerRefresh.value++;
    });

    // Theme chosen on the Settings screen (System / Light / Dark).
    final themeMode =
        ref.watch(appSettingsProvider).value?.themeMode ?? ThemeMode.system;

    return MaterialApp.router(
      title: 'SplitSplit',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}
