import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'art/palette.dart';
import 'domain/progress.dart';
import 'l10n/gen/app_localizations.dart';
import 'state/providers.dart';
import 'ui/ending_screen.dart';
import 'ui/level_screen.dart';
import 'ui/map_screen.dart';
import 'ui/title_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const TitleScreen()),
      GoRoute(path: '/map', builder: (_, _) => const MapScreen()),
      GoRoute(
        path: '/level/:n',
        redirect: (context, state) {
          final n = int.tryParse(state.pathParameters['n'] ?? '');
          if (n == null || n < 1 || n > levelCount) return '/map';
          if (!ref.read(progressProvider).isUnlocked(n)) return '/map';
          return null;
        },
        builder: (_, state) => LevelScreen(number: int.parse(state.pathParameters['n']!)),
      ),
      GoRoute(
        path: '/ending',
        redirect: (_, _) => ref.read(progressProvider).isCompleted(levelCount) ? null : '/map',
        builder: (_, _) => const EndingScreen(),
      ),
    ],
  );
});

class KiroweenApp extends ConsumerWidget {
  const KiroweenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => '${AppLocalizations.of(c).appTitle} · ${AppLocalizations.of(c).subtitle}',
      debugShowCheckedModeBanner: false,
      theme: Palette.themeData(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
