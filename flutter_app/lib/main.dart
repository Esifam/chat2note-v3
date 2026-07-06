import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'background_send.dart';
import 'core/theme.dart';
import 'l10n/generated/app_localizations.dart';
import 'state/providers.dart';
import 'ui/shell.dart';

const String version = '1.0.3';

@pragma('vm:entry-point')
Future<void> backgroundSendMain() => runBackgroundSendWorker();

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
    final fontScale = state.settings.fontScale;
    final localeCode = state.settings.locale;

    return MaterialApp(
      title: 'Chat2note',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(hue),
      darkTheme: buildDarkTheme(hue),
      themeMode: resolveThemeMode(state.settings.theme),
      locale: localeCode == 'system' ? null : Locale(localeCode),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(fontScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AppShell(),
    );
  }
}
