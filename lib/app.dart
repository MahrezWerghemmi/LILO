import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/auth_state.dart';
import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'controllers/settings_controller.dart';

class LiloApp extends ConsumerStatefulWidget {
  const LiloApp({super.key});

  @override
  ConsumerState<LiloApp> createState() => _LiloAppState();
}

class _LiloAppState extends ConsumerState<LiloApp> {
  late final AuthState _auth;
  late final GoRouter _router;
  late final DeferredAuthRefresh _authRefresh;

  @override
  void initState() {
    super.initState();
    _auth = ref.read(authStateProvider);
    _authRefresh = DeferredAuthRefresh(_auth);
    _router = createAppRouter(_auth, _authRefresh);
  }

  @override
  void dispose() {
    _router.dispose();
    _authRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    return MaterialApp.router(
      title: 'Lilo Study',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: _router,
    );
  }
}
