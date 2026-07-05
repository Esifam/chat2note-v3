import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/filename.dart';
import '../../domain/models.dart';
import '../../services/image_picker_service.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';
import 'message_bubble.dart';

class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key});

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _smallCtrl = TextEditingController();
  final _bigCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _editing = false;
  String? _deleteTarget;
  PickedImage? _pendingImage;
  bool _pickingImage = false;

  @override
  void dispose() {
    _smallCtrl.dispose();
    _bigCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appNotifierProvider);
    final notifier = ref.read(appNotifierProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    final contact = state.contacts
        .firstWhere((c) => c.id == state.activeContactId, orElse: () => _nullContact);
    if (state.activeContactId == null || contact.id == '__null') {
      return Scaffold(
        appBar: AppBar(title: const Text('发送')),
        body: const Center(child: Text('请先在「全部」中添加笔记')),
      );
    }

    final messages = state.messagesByContact[contact.id] ?? const <Message>[];
    _scrollToBottom();

    // Handle inbound share intent: fill composer text + attach image.
    final pending = state.pendingShare;
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (pending.text != null && pending.text!.isNotEmpty) {
          _smallCtrl.text = pending.text!;
          _bigCtrl.text = pending.text!;
        }
        if (pending.imageDataUrl != null && pending.imageDataUrl!.isNotEmpty) {
          final ext = extFromDataUrl(pending.imageDataUrl!);
          final fname = buildImageFilename(
            contact.name,
            DateTime.now().millisecondsSinceEpoch,
            ext,
          );
          setState(() {
            _pendingImage =
                PickedImage(dataUrl: pending.imageDataUrl!, filename: fname);
          });
        }
        notifier.consumePendingShare();
        FocusScope.of(context).requestFocus(FocusNode());
      });
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => notifier.setActiveTab(TabKey.address),
        ),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor:
                  HSVColor.fromAHSV(1.0, (int.tryParse(contact.color) ?? 150).toDouble(), 0.4, 0.85)
                      .toColor(),
              child: Text(contact.emoji, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(contact.name,
                      style: Theme.of(context).textTheme.titleMedium),
                  Row(children: [
                    Icon(Icons.folder_outlined, size: 12, color: cs.onSurfaceVariant),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        contact.fileAddress,
                        style: TextStyle(
                            fontSize: 11, color: cs.onSurfaceVariant),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) async {
                if (v == 'clear') {
                  final ok = await _confirmClear(context);
                  if (ok) await notifier.clearChat(contact.id);
                } else if (v == 'rebind') {
                  await notifier.rebindFolder(contact.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已重新绑定 ${contact.fileAddress}')),
                    );
                  }
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'clear', child: Text('清空聊天')),
                const PopupMenuItem(value: 'rebind', child: Text('重新绑定文件夹')),
              ],
            ),
          ],
        ),
      ),
      body: _editing
          ? _buildEditor(context, ref, contact)
          : Column(
              children: [
                if (contact.folderPath == null || contact.folderPath!.isEmpty)
                  _noFolderBanner(context,
                      rebind: () async {
                        final ok = await notifier.rebindFolder(contact.id);
                        if (context.mounted && ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已重新绑定文件夹')),
                          );
                        }
                      }),
                if (!state.allFilesGranted)
                  _permBanner(context,
                      grant: () => notifier.requestPermission(),
                      refresh: () => notifier.refreshPermission()),
                Expanded(
                  child: messages.isEmpty
                      ? _welcome(cs)
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          itemCount: messages.length,
                          itemBuilder: (context, i) {
                            final m = messages[i];
                            return MessageBubble(
                              message: m,
                              onPreview: m.role == MessageRole.assistant && m.content.isNotEmpty
                                  ? () => _showPreview(context, contact, m)
                                  : null,
                              onCopy: m.content.isNotEmpty
                                  ? () async {
                                      await Clipboard.setData(
                                          ClipboardData(text: m.content));
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text('已复制内容')));
                                      }
                                    }
                                  : null,
                              onReSave: m.role == MessageRole.assistant &&
                                      m.content.isNotEmpty
                                  ? () {
                                      notifier.reSaveMd(m.id);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content: Text(
                                                  '已重新保存 ${m.fileName ?? ""}')));
                                    }
                                  : null,
                              onRetry: m.role == MessageRole.assistant
                                  ? () => notifier.retryMessage(m.id)
                                  : null,
                              onDelete: () =>
                                  setState(() => _deleteTarget = m.id),
                            );
                          },
                        ),
                ),
                if (_deleteTarget != null)
                  _deleteDialog(context, ref, contact, _deleteTarget!),
                _buildComposer(context, ref, contact),
              ],
            ),
    );
  }

  Widget _welcome(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline_rounded,
                size: 80, color: cs.onSurfaceVariant),
            const SizedBox(height: 16),
            Text('发送任意文字或想法',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('AI 会自动整理为 Obsidian Markdown 笔记',
                style: TextStyle(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _permBanner(BuildContext context,
      {required VoidCallback grant, required VoidCallback refresh}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(Icons.folder_shared_outlined, color: cs.onTertiaryContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '笔记保存需要「所有文件访问」权限',
            style: TextStyle(color: cs.onTertiaryContainer, fontSize: 12),
          ),
        ),
        FilledButton(onPressed: grant, child: const Text('授予')),
        TextButton(onPressed: refresh, child: const Text('已授权')),
      ]),
    );
  }

  Widget _noFolderBanner(BuildContext context,
      {required VoidCallback rebind}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(Icons.folder_off_outlined, color: cs.onErrorContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '该笔记未绑定保存文件夹',
            style: TextStyle(color: cs.onErrorContainer, fontSize: 12),
          ),
        ),
        FilledButton.tonal(
          onPressed: rebind,
          style: FilledButton.styleFrom(
            backgroundColor: cs.onErrorContainer,
            foregroundColor: cs.errorContainer,
          ),
          child: const Text('绑定'),
        ),
      ]),
    );
  }

  Widget _buildComposer(BuildContext context, WidgetRef ref, Contact contact) {
    final cs = Theme.of(context).colorScheme;
    final sending = ref.watch(appNotifierProvider.select((s) => s.sending));

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_pendingImage != null) _pendingPreview(cs),
          Padding(
            padding: EdgeInsets.fromLTRB(8, 6, 8, 6 + MediaQuery.viewInsetsOf(context).bottom),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: '选择图片',
                  icon: _pickingImage
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: _pickingImage ? null : () => _pickImage(context),
                ),
                IconButton(
                  tooltip: '展开编辑',
                  icon: const Icon(Icons.keyboard_alt_outlined),
                  onPressed: () {
                    _bigCtrl.text = _smallCtrl.text;
                    setState(() => _editing = true);
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: _smallCtrl,
                    minLines: 1,
                    maxLines: 5,
                    enabled: !sending,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: '输入内容（回车发送）',
                      filled: true,
                      fillColor: cs.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: sending ? null : (v) => _send(v),
                  ),
                ),
                const SizedBox(width: 6),
                sending
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                        ),
                      )
                    : IconButton.filled(
                        icon: const Icon(Icons.send),
                        onPressed: () => _send(_smallCtrl.text),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendingPreview(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              _dataUrlToBytes(_pendingImage!.dataUrl),
              width: 48,
              height: 48,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _pendingImage!.filename,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            iconSize: 18,
            onPressed: () => setState(() => _pendingImage = null),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(BuildContext context) async {
    if (_pickingImage) return;
    setState(() => _pickingImage = true);
    try {
      final picked = await showModalBottomSheet<PickedImage?>(
        context: context,
        showDragHandle: true,
        builder: (sheetCtx) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_outlined),
                  title: const Text('从图库选'),
                  onTap: () async {
                    final r = await ImagePickerService.pickViaGallery();
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, r);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('拍照'),
                  onTap: () async {
                    final r = await ImagePickerService.pickViaCamera();
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, r);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: const Text('从文件选'),
                  onTap: () async {
                    final r = await ImagePickerService.pickViaFile();
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, r);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
      if (picked != null && mounted) {
        setState(() => _pendingImage = picked);
      }
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Widget _buildEditor(BuildContext context, WidgetRef ref, Contact contact) {
    final cs = Theme.of(context).colorScheme;
    final sending = ref.watch(appNotifierProvider.select((s) => s.sending));

    return Column(
      children: [
        Material(
          color: cs.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: '选择图片',
                  icon: _pickingImage
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: _pickingImage ? null : () => _pickImage(context),
                ),
                IconButton(
                  tooltip: '收起',
                  icon: const Icon(Icons.keyboard_hide_outlined),
                  onPressed: () {
                    _smallCtrl.text = _bigCtrl.text;
                    setState(() => _editing = false);
                  },
                ),
                Expanded(
                  child: Text(
                    '编辑（字数 ${_bigCtrl.text.characters.length}）',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                ),
                FilledButton.icon(
                  onPressed: sending ? null : () => _send(_bigCtrl.text),
                  icon: sending
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                  label: const Text('发送'),
                ),
              ],
            ),
          ),
        ),
        if (_pendingImage != null) _pendingPreview(cs),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _bigCtrl,
              autofocus: true,
              expands: true,
              maxLines: null,
              minLines: null,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: '在这里写下你的想法...',
                filled: true,
                fillColor: cs.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.outline),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '提示：长篇内容编辑，回车换行',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    final pending = _pendingImage;
    if (trimmed.isEmpty && pending == null) return;
    final notifier = ref.read(appNotifierProvider.notifier);
    final activeContact = ref
        .read(appNotifierProvider)
        .contacts
        .firstWhere(
          (c) => c.id == ref.read(appNotifierProvider).activeContactId,
          orElse: () => _nullContact,
        );
    _smallCtrl.clear();
    _bigCtrl.clear();
    setState(() {
      _editing = false;
      _pendingImage = null;
    });
    FocusScope.of(context).unfocus();
    ImageInput? imageInput;
    if (pending != null && activeContact.id != '__null') {
      final ext = extFromDataUrl(pending.dataUrl);
      final fname = buildImageFilename(
        activeContact.name,
        DateTime.now().millisecondsSinceEpoch,
        ext,
      );
      imageInput = ImageInput(pending.dataUrl, fname);
    }
    await notifier.sendMessage(trimmed, imageInput);
  }

  void _showPreview(BuildContext context, Contact contact, Message m) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.85,
          child: Column(
            children: [
              ListTile(
                title: Text(m.fileName ?? 'Preview'),
                trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SelectableText(m.content,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _deleteDialog(
      BuildContext context, WidgetRef ref, Contact contact, String id) {
    Future.microtask(() async {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      final ok = await showDialog<bool>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('删除该条对话'),
          content: const Text('确定删除这条消息及其对应的提问吗？'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('取消')),
            FilledButton.tonal(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('删除')),
          ],
        ),
      );
      if (ok == true) {
        await ref.read(appNotifierProvider.notifier).deleteMessagePair(id);
      }
      if (mounted) setState(() => _deleteTarget = null);
    });
    return const SizedBox.shrink();
  }

  Future<bool> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空聊天'),
        content: const Text('确定清空该笔记的全部发送记录？笔记文件不会被删除。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('清空')),
        ],
      ),
    );
    return ok ?? false;
  }
}

// Avoid null-check overhead: sentinel for "no active contact".
final Contact _nullContact = Contact(
  id: '__null',
  name: '',
  emoji: '',
  color: '0',
  fileAddress: '',
  hasDirHandle: false,
  isDefault: false,
  createdAt: 0,
  messageCount: 0,
);

Uint8List _dataUrlToBytes(String dataUrl) {
  final comma = dataUrl.indexOf(',');
  final b64 = comma >= 0 ? dataUrl.substring(comma + 1) : dataUrl;
  try {
    return base64Decode(b64);
  } catch (_) {
    return Uint8List(0);
  }
}