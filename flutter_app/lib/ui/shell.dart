import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../state/providers.dart';
import 'address/address_view.dart';
import 'chat/chat_view.dart';
import 'settings/settings_view.dart';
import 'splash.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appNotifierProvider);
    final notifier = ref.read(appNotifierProvider.notifier);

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
          if (tab == TabKey.chat && state.activeContactId == null) {
            notifier.openDefaultChat();
          } else {
            notifier.setActiveTab(tab);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: '地址',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: '聊天',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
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