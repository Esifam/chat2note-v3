import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../state/providers.dart';
import '../services/share_intent.dart';
import '../l10n/l10n.dart';
import 'address/address_view.dart';
import 'chat/chat_view.dart';
import 'settings/settings_view.dart';
import 'splash.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShareIntentService.setIntentListener(() {
      return ref.read(appNotifierProvider.notifier).checkShareIntent();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ShareIntentService.setIntentListener(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final notifier = ref.read(appNotifierProvider.notifier);
      // Reconcile UI sending state + surface background-completed messages.
      unawaited(notifier.refreshOnResume());
      notifier.checkShareIntent();
      // Safety net: re-save files for any assistant messages the background
      // engine completed but whose files never got persisted.
      unawaited(notifier.recoverUnsavedOnOpen());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final appState = ref.read(appNotifierProvider);
      if (appState.sending) {
        ref.read(appNotifierProvider.notifier).ensureBackgroundWorkService();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appNotifierProvider);
    final notifier = ref.read(appNotifierProvider.notifier);
    final l10n = context.l10n;

    if (!state.hydrated) {
      return const Splash();
    }

    return Scaffold(
      body: SafeArea(
        top: true,
        child: _buildPage(context, ref, state.activeTab),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex(state.activeTab),
        onDestinationSelected: (i) {
          final tab = _indexToTab(i);
          if (tab == TabKey.chat) {
            notifier.openDefaultChat();
          } else {
            notifier.setActiveTab(tab);
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder),
            label: l10n.tabAll,
          ),
          NavigationDestination(
            icon: const Icon(Icons.send_outlined),
            selectedIcon: const Icon(Icons.send),
            label: l10n.tabSend,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: l10n.tabSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildPage(BuildContext context, WidgetRef ref, TabKey tab) {
    return switch (tab) {
      TabKey.address => const AddressView(),
      TabKey.chat => const ChatView(),
      TabKey.settings => const SettingsView(),
    };
  }

  int _tabIndex(TabKey t) {
    return switch (t) {
      TabKey.address => 0,
      TabKey.chat => 1,
      TabKey.settings => 2,
    };
  }

  TabKey _indexToTab(int i) {
    return switch (i) {
      0 => TabKey.address,
      2 => TabKey.settings,
      _ => TabKey.chat,
    };
  }
}
