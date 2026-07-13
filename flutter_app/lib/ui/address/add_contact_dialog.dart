import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';

class AddContactDialog extends ConsumerStatefulWidget {
  final Contact? contact;

  const AddContactDialog({super.key, this.contact});

  @override
  ConsumerState<AddContactDialog> createState() => _AddContactDialogState();
}

class _AddContactDialogState extends ConsumerState<AddContactDialog> {
  final _nameCtrl = TextEditingController();
  String _emoji = '';
  int _hue = 150;
  String? _folderPath;
  String? _configFilePath;
  bool _makeDefault = false;
  bool _pickingFolder = false;
  bool _pickingConfig = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final contact = widget.contact;
    if (contact != null) {
      _nameCtrl.text = contact.name;
      _emoji = contact.emoji;
      _hue = int.tryParse(contact.color) ?? 150;
      _folderPath = contact.folderPath;
      _configFilePath = contact.configFilePath;
      _makeDefault = contact.isDefault;
    } else {
      _emoji = avatarEmojis[DateTime.now().millisecondsSinceEpoch %
          avatarEmojis.length];
      _hue = avatarHues[DateTime.now().microsecondsSinceEpoch %
          avatarHues.length];
    }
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

  Future<void> _pickConfigFile() async {
    if (_pickingConfig) return;
    setState(() => _pickingConfig = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path;
        if (path != null) {
          setState(() => _configFilePath = path);
        }
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) setState(() => _pickingConfig = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(appNotifierProvider.notifier);
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(widget.contact == null ? l10n.addNote : l10n.editNote),
      content: SingleChildScrollView(
        child: SizedBox(
        width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l10n.noteName),
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              Text(l10n.avatar, style: Theme.of(context).textTheme.bodySmall),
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
              Text(l10n.themeColor,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: avatarHues.map((h) {
                    final selected = h == _hue;
                    return GestureDetector(
                      onTap: () => setState(() => _hue = h),
                      child: Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: HSVColor.fromAHSV(
                            1.0,
                            h.toDouble(),
                            0.35,
                            0.45,
                          ).toColor(),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: cs.onSurface, width: 3)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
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
                              _folderPath == null
                                  ? l10n.selectSaveFolder
                                  : l10n.saveFolderSelected,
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
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickingConfig ? null : _pickConfigFile,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _configFilePath == null
                        ? cs.tertiaryContainer
                        : cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _configFilePath == null
                          ? cs.outlineVariant
                          : cs.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        color: _configFilePath == null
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
                              l10n.customConfig,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _configFilePath == null
                                    ? cs.onTertiaryContainer
                                    : cs.onSecondaryContainer,
                                fontSize: 13,
                              ),
                            ),
                            if (_configFilePath != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                _configFilePath!.split('/').last,
                                style: TextStyle(
                                  color: cs.onSecondaryContainer,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_pickingConfig)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      if (_configFilePath != null)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () =>
                              setState(() => _configFilePath = null),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.setAsDefaultNote),
                value: _makeDefault,
                onChanged: (v) => setState(() => _makeDefault = v),
              ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: cs.error, fontSize: 12)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () async {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) {
              setState(() => _error = l10n.enterNoteName);
              return;
            }
            if (_folderPath == null) {
              setState(() => _error = l10n.selectFolderFirst);
              return;
            }
            if (widget.contact == null) {
              final contact = await notifier.addContact(
                name: name,
                emoji: _emoji,
                color: _hue.toString(),
                folderPath: _folderPath!,
                makeDefault: _makeDefault,
                configFilePath: _configFilePath,
              );
              if (context.mounted) {
                Navigator.pop(context);
                await notifier.openContact(contact.id);
              }
            } else {
              await notifier.updateContact(
                id: widget.contact!.id,
                name: name,
                emoji: _emoji,
                color: _hue.toString(),
                folderPath: _folderPath!,
                makeDefault: _makeDefault,
                configFilePath: _configFilePath,
                clearConfigFilePath: _configFilePath == null &&
                    widget.contact?.configFilePath != null,
              );
              if (context.mounted) Navigator.pop(context);
            }
          },
          child: Text(widget.contact == null ? l10n.add : l10n.save),
        ),
      ],
    );
  }
}
