import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/default_settings.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';

class AddContactDialog extends ConsumerStatefulWidget {
  const AddContactDialog({super.key});

  @override
  ConsumerState<AddContactDialog> createState() => _AddContactDialogState();
}

class _AddContactDialogState extends ConsumerState<AddContactDialog> {
  final _nameCtrl = TextEditingController();
  String _emoji = '';
  bool _makeDefault = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emoji = avatarEmojis[DateTime.now().millisecondsSinceEpoch %
        avatarEmojis.length];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(appNotifierProvider.notifier);

    return AlertDialog(
      title: const Text('添加联系人'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: '联系人名称'),
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 16),
            Text('头像', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  childAspectRatio: 1,
                  mainAxisSpacing: 8,
                ),
                itemCount: avatarEmojis.length,
                itemBuilder: (context, i) {
                  final e = avatarEmojis[i];
                  final selected = e == _emoji;
                  return GestureDetector(
                    onTap: () => setState(() => _emoji = e),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primaryContainer
                            : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        border: selected
                            ? Border.all(color: cs.primary, width: 2)
                            : null,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Auto-bound Documents/<name> notice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.folder, color: cs.onTertiaryContainer, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '将自动绑定到设备 Documents/<名称>/ 文件夹',
                      style: TextStyle(
                          color: cs.onTertiaryContainer, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('设为默认联系人'),
              value: _makeDefault,
              onChanged: (v) => setState(() => _makeDefault = v),
            ),
            if (_error != null)
              Text(_error!, style: TextStyle(color: cs.error, fontSize: 12)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () async {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) {
              setState(() => _error = '请输入联系人名称');
              return;
            }
            final contact = await notifier.addContact(
              name: name,
              emoji: _emoji,
              makeDefault: _makeDefault,
            );
            if (context.mounted) {
              Navigator.pop(context);
              await notifier.openContact(contact.id);
            }
          },
          child: const Text('添加'),
        ),
      ],
    );
  }
}