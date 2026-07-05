import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'l10n/generated/app_localizations.dart';
import 'state/providers.dart';
import 'ui/shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: Chat2noteApp()));
}

class Chat2noteApp extends ConsumerWidget {
  const Chat2noteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appNotifierProvider);
    final hue = state.settings.themeHue;

    return MaterialApp(
      title: 'Chat2note',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(hue),
      darkTheme: buildDarkTheme(hue),
      themeMode: resolveThemeMode(state.settings.theme),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh'),
        Locale('en'),
      ],
      home: const AppShell(),
    );
  }
}