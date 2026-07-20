import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';
import 'add_contact_dialog.dart';

class AddressView extends ConsumerStatefulWidget {
  const AddressView({super.key});

  @override
  ConsumerState<AddressView> createState() => _AddressViewState();
}

class _AddressViewState extends ConsumerState<AddressView> {
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appNotifierProvider);
    final notifier = ref.read(appNotifierProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    final filtered = state.contacts.where((c) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          (c.lastMessage ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat2note'),
        actions: [
          IconButton(
            tooltip: l10n.search,
            icon: const Icon(Icons.search),
            onPressed: () async {
              final picked = await showSearch<String>(
                context: context,
                delegate: _ContactsSearchDelegate(
                  contacts: state.contacts,
                  searchFieldLabelText: l10n.searchNotes,
                ),
              );
              if (picked != null && picked.isNotEmpty && context.mounted) {
                await notifier.openContact(picked);
              }
            },
          ),
          IconButton(
            tooltip: l10n.addNote,
            icon: const Icon(Icons.person_add_alt),
            onPressed: () => _openAddDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: l10n.searchNoteContent,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _search = '');
                          notifier.searchMessages('');
                        },
                      ),
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onChanged: (v) {
              setState(() => _search = v.trim());
              notifier.searchMessages(_search);
            },
            ),
          ),
          if (state.allFilesGranted == false)
            _PermissionBanner(
              onGrant: () => notifier.requestPermission(),
              onRefresh: () => notifier.refreshPermission(),
            ),
          Expanded(
            child: _search.isNotEmpty
                ? _buildSearchResults(
                    context, ref, filtered, state.searchHits, _search)
                : filtered.isEmpty
                    ? _EmptyState(hasAny: state.contacts.isNotEmpty)
                    : ReorderableListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    buildDefaultDragHandles: false,
                    itemCount: filtered.length,
                    onReorderItem: (oldIndex, newIndex) =>
                        notifier.reorderContacts(oldIndex, newIndex),
                    itemBuilder: (context, i) {
                      final c = filtered[i];
                      return Dismissible(
                        key: ValueKey(c.id),
                        background: Container(
                          color: cs.errorContainer,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: Icon(Icons.delete, color: cs.onErrorContainer),
                        ),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) async {
                          return await _confirmDelete(context, c.name);
                        },
                        onDismissed: (_) =>
                            notifier.deleteContact(c.id),
                        child: Column(
                          children: [
                            ListTile(
                              leading: GestureDetector(
                                onLongPress: () => _openEditDialog(context, c),
                                child: CircleAvatar(
                                  backgroundColor: _hueColor(
                                    int.tryParse(c.color) ?? 150,
                                  ),
                                  child: Text(
                                    c.emoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                ),
                              ),
                              title: ReorderableDelayedDragStartListener(
                                index: i,
                                child: Row(
                                  children: [
                                    Text(
                                      c.name,
                                      style:
                                          Theme.of(context).textTheme.bodyLarge,
                                    ),
                                    if (c.isDefault) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: cs.secondaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          l10n.defaultBadge,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: cs.onSecondaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              subtitle: ReorderableDelayedDragStartListener(
                                index: i,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.folder_outlined,
                                            size: 12,
                                            color: cs.onSurfaceVariant),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            c.fileAddress,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                    color:
                                                        cs.onSurfaceVariant),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if ((c.lastMessage ?? '').isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          c.lastMessage!,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                  color: cs.onSurfaceVariant),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                onSelected: (v) async {
                                  if (v == 'default') {
                                    await notifier.setDefaultContact(c.id);
                                  } else if (v == 'delete') {
                                    if (await _confirmDelete(context, c.name)) {
                                      await notifier.deleteContact(c.id);
                                    }
                                  } else if (v == 'rebind') {
                                    final ok =
                                        await notifier.rebindFolder(c.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(ok
                                                ? context.l10n
                                                    .reboundTo(c.fileAddress)
                                                : context
                                                    .l10n.selectionCanceled)),
                                      );
                                    }
                                  } else if (v == 'config') {
                                    await notifier.bindConfigFile(c.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(context.l10n.boundTo(
                                            c.configFilePath
                                                    ?.split('/')
                                                    .last ??
                                                '',
                                          )),
                                        ),
                                      );
                                    }
                                  } else if (v == 'clearConfig') {
                                    await notifier.clearConfigFile(c.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              context.l10n.configCleared),
                                        ),
                                      );
                                    }
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                      value: 'default',
                                      child: Text(l10n.setAsDefaultNote)),
                                  PopupMenuItem(
                                      value: 'rebind',
                                      child: Text(l10n.rebindFolder)),
                                  PopupMenuItem(
                                      value: 'config',
                                      child: Text(l10n.customConfig)),
                                  if (c.configFilePath != null)
                                    PopupMenuItem(
                                        value: 'clearConfig',
                                        child: Text(l10n.clearConfig)),
                                  PopupMenuItem(
                                      value: 'delete',
                                      child: Text(l10n.deleteNote)),
                                ],
                              ),
                              onTap: () => notifier.openContact(c.id),
                            ),
                            const Divider(height: 1, indent: 72),
                            ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddDialog(context),
        icon: const Icon(Icons.person_add_alt),
        label: Text(l10n.add),
      ),
    );
  }

  Future<void> _openAddDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (_) => const AddContactDialog(),
    );
  }

  Future<void> _openEditDialog(BuildContext context, Contact contact) async {
    await showDialog(
      context: context,
      builder: (_) => AddContactDialog(contact: contact),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String name) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteNote),
        content: Text(context.l10n.confirmDeleteNote(name)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.cancel)),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.delete)),
        ],
      ),
    );
    return res ?? false;
  }
}

class _PermissionBanner extends StatelessWidget {
  final VoidCallback onGrant;
  final VoidCallback onRefresh;
  const _PermissionBanner({required this.onGrant, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.folder_shared_outlined, color: cs.onTertiaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.allFilesPermissionTitle,
                  style: TextStyle(
                    color: cs.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.allFilesPermissionBody,
                  style: TextStyle(
                      color: cs.onTertiaryContainer, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: onGrant,
                child: Text(context.l10n.grant),
              ),
              TextButton(
                onPressed: onRefresh,
                child: Text(context.l10n.refreshGranted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _buildSearchResults(
    BuildContext context,
    WidgetRef ref,
    List<Contact> matchedContacts,
    List<MessageSearchHit> hits,
    String search,
  ) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(appNotifierProvider.notifier);

    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        if (matchedContacts.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              context.l10n.notes,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ...matchedContacts.map((c) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: _hueColor(int.tryParse(c.color) ?? 150),
                  child: Text(c.emoji, style: const TextStyle(fontSize: 22)),
                ),
                title: Text(c.name),
                subtitle: Text(c.fileAddress),
                onTap: () => notifier.openContact(c.id),
              )),
          const SizedBox(height: 8),
        ],
        if (hits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              context.l10n.sendRecords,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ...hits.map((h) {
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _hueColor(int.tryParse(h.contact.color) ?? 150),
                child:
                    Text(h.contact.emoji, style: const TextStyle(fontSize: 22)),
              ),
              title: Text(h.contact.name),
              subtitle: _highlight(context, h.snippet, search),
              onTap: () => notifier.openContact(h.contact.id),
            );
          }),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                context.l10n.noMatchingSendRecords,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _highlight(BuildContext context, String snippet, String query) {
    final q = query.toLowerCase();
    final cs = Theme.of(context).colorScheme;
    if (q.isEmpty) {
      return Text(snippet, maxLines: 2, overflow: TextOverflow.ellipsis);
    }
    final lower = snippet.toLowerCase();
    final start = lower.indexOf(q);
    if (start < 0) {
      return Text(snippet, maxLines: 2, overflow: TextOverflow.ellipsis);
    }
    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: Theme.of(context).textTheme.bodySmall,
        children: [
          TextSpan(text: snippet.substring(0, start)),
          TextSpan(
            text: snippet.substring(start, start + query.length),
            style: TextStyle(
              color: cs.onPrimary,
              backgroundColor: cs.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: snippet.substring(start + query.length)),
        ],
      ),
    );
  }

class _EmptyState extends StatelessWidget {
  final bool hasAny;
  const _EmptyState({required this.hasAny});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasAny ? Icons.search_off : Icons.people_outline,
              size: 80,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              hasAny ? context.l10n.noMatchingNotes : context.l10n.noNotesYet,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              hasAny ? context.l10n.tryAnotherKeyword : context.l10n.tapAddToStart,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

Color _hueColor(int hue) {
  return HSVColor.fromAHSV(1.0, hue.toDouble(), 0.3, 0.75).toColor();
}

class _ContactsSearchDelegate extends SearchDelegate<String> {
  _ContactsSearchDelegate({
    required this.contacts,
    required this.searchFieldLabelText,
  });

  final List<Contact> contacts;
  final String searchFieldLabelText;

  @override
  String get searchFieldLabel => searchFieldLabelText;

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final q = query.toLowerCase();
    final filtered = contacts.where((c) {
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          (c.lastMessage ?? '').toLowerCase().contains(q);
    }).toList();
    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        final c = filtered[i];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: _hueColor(int.tryParse(c.color) ?? 150),
            child: Text(c.emoji, style: const TextStyle(fontSize: 22)),
          ),
          title: Text(c.name),
          subtitle: Text(c.fileAddress),
          onTap: () => close(context, c.id),
        );
      },
    );
  }
}
