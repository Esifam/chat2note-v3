import 'package:file_picker/file_picker.dart';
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
  String? _folderPath;
  bool _makeDefault = false;
  bool _pickingFolder = false;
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

  Future<void> _pickFolder() async {
    if (_pickingFolder) return;
    setState(() => _pickingFolder = true);
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      if (result != null) {
        setState(() => _folderPath = result);
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) setState(() => _pickingFolder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(appNotifierProvider.notifier);

    return AlertDialog(
      title: const Text('添加笔记'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: '笔记名称'),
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
            // Folder picker
            InkWell(
              onTap: _pickingFolder ? null : _pickFolder,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _folderPath == null
                      ? cs.tertiaryContainer
                      : cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _folderPath == null
                        ? cs.outlineVariant
                        : cs.primary.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      _folderPath == null
                          ? Icons.folder_open_outlined
                          : Icons.folder,
                      color: _folderPath == null
                          ? cs.onTertiaryContainer
                          : cs.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _folderPath == null ? '点击选择保存文件夹' : '保存文件夹已选择',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _folderPath == null
                                  ? cs.onTertiaryContainer
                                  : cs.onSecondaryContainer,
                              fontSize: 13,
                            ),
                          ),
                          if (_folderPath != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              _folderPath!,
                              style: TextStyle(
                                color: cs.onSecondaryContainer,
                                fontSize: 11,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_pickingFolder)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('设为默认笔记'),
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
              setState(() => _error = '请输入笔记名称');
              return;
            }
            if (_folderPath == null) {
              setState(() => _error = '请先选择保存文件夹');
              return;
            }
            final contact = await notifier.addContact(
              name: name,
              emoji: _emoji,
              folderPath: _folderPath!,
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