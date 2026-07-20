import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/filename.dart';
import '../../l10n/l10n.dart';
import '../../domain/models.dart';
import '../../services/image_picker_service.dart';
import '../../services/audio_recorder_service.dart';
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
  RecordedAudio? _pendingAudio;
  bool _pickingImage = false;
  bool _recording = false;
  bool _recordPressActive = false;
  double _recordProgress = 0;
  Timer? _recordTimer;
  int? _recordStartedAt;
  final _audioRecorder = AudioRecorderService();
  Timer? _sendingPoll;
  String? _lastContactId;
  int _lastMessageCount = 0;
  bool _userScrolling = false;
  int _scrollGeneration = 0;

  @override
  void dispose() {
    _sendingPoll?.cancel();
    _smallCtrl.dispose();
    _bigCtrl.dispose();
    _scrollCtrl.dispose();
    _recordTimer?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }

  bool get _isNearBottom {
    if (!_scrollCtrl.hasClients) return true;
    return _scrollCtrl.position.extentAfter < 220;
  }

  void _scrollToBottom({bool animated = true}) {
    final generation = ++_scrollGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients && generation == _scrollGeneration) {
        if (animated && (_userScrolling || !_isNearBottom)) return;
        final target = _scrollCtrl.position.maxScrollExtent;
        if (animated) {
          _scrollCtrl.animateTo(
            target,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          );
        } else {
          _scrollCtrl.jumpTo(target);
        }
      }
    });
  }

  void _updateSendingPoll(bool sending) {
    if (sending && _sendingPoll == null) {
      _sendingPoll = Timer.periodic(const Duration(seconds: 2), (_) {
        if (!mounted) {
          _sendingPoll?.cancel();
          _sendingPoll = null;
          return;
        }
        final notifier = ref.read(appNotifierProvider.notifier);
        final currentSending = ref.read(appNotifierProvider).sending;
        if (!currentSending) {
          _sendingPoll?.cancel();
          _sendingPoll = null;
          return;
        }
        notifier.refreshOnResume();
      });
    } else if (!sending && _sendingPoll != null) {
      _sendingPoll?.cancel();
      _sendingPoll = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appNotifierProvider);
    final notifier = ref.read(appNotifierProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    final contact = state.contacts.firstWhere(
      (c) => c.id == state.activeContactId,
      orElse: () => _nullContact,
    );
    if (state.activeContactId == null || contact.id == '__null') {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.send)),
        body: Center(child: Text(context.l10n.addNoteFirst)),
      );
    }

    final messages = state.messagesByContact[contact.id] ?? const <Message>[];
    if (_lastContactId != contact.id) {
      _lastContactId = contact.id;
      _lastMessageCount = messages.length;
      _scrollToBottom(animated: false);
    } else if (messages.length > _lastMessageCount) {
      _lastMessageCount = messages.length;
      _scrollToBottom();
    } else {
      _lastMessageCount = messages.length;
    }

    // While a send is in flight (handled by the background engine), poll the
    // background's busy state every ~2s so the spinner clears and the freshly
    // completed AI reply appears even if the app stayed in the foreground.
    _updateSendingPoll(state.sending);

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
            _pendingImage = PickedImage(
              dataUrl: pending.imageDataUrl!,
              filename: fname,
            );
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
              backgroundColor: HSVColor.fromAHSV(
                1.0,
                (int.tryParse(contact.color) ?? 150).toDouble(),
                0.3,
                0.75,
              ).toColor(),
              child: Text(contact.emoji, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        size: 12,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          contact.fileAddress,
                          style: TextStyle(
                            fontSize: 11,
                            color: cs.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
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
                      SnackBar(
                        content: Text(context.l10n.reboundTo(contact.fileAddress)),
                      ),
                    );
                  }
                } else if (v == 'config') {
                  await notifier.bindConfigFile(contact.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.l10n.boundTo(
                          contact.configFilePath?.split('/').last ?? '',
                        )),
                      ),
                    );
                  }
                } else if (v == 'clearConfig') {
                  await notifier.clearConfigFile(contact.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.configCleared)),
                    );
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'clear', child: Text(context.l10n.clearChat)),
                PopupMenuItem(
                  value: 'rebind',
                  child: Text(context.l10n.rebindFolder),
                ),
                PopupMenuItem(
                  value: 'config',
                  child: Text(context.l10n.customConfig),
                ),
                if (contact.configFilePath != null)
                  PopupMenuItem(
                    value: 'clearConfig',
                    child: Text(context.l10n.clearConfig),
                  ),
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
                  _noFolderBanner(
                    context,
                    rebind: () async {
                      final ok = await notifier.rebindFolder(contact.id);
                      if (context.mounted && ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.reboundFolderDone)),
                        );
                      }
                    },
                  ),
                if (!state.allFilesGranted)
                  _permBanner(
                    context,
                    grant: () => notifier.requestPermission(),
                    refresh: () => notifier.refreshPermission(),
                  ),
                Expanded(
                  child: messages.isEmpty
                      ? _welcome(cs)
                      : NotificationListener<UserScrollNotification>(
                          onNotification: (notification) {
                            _userScrolling =
                                notification.direction != ScrollDirection.idle;
                            return false;
                          },
                          child: ListView.builder(
                            controller: _scrollCtrl,
                            scrollCacheExtent: ScrollCacheExtent.pixels(480),
                            addAutomaticKeepAlives: false,
                            addRepaintBoundaries: true,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            itemCount: messages.length,
                            itemBuilder: (context, i) {
                              final m = messages[i];
                              return MessageBubble(
                                key: ValueKey(m.id),
                                message: m,
                                onPreview:
                                    m.role == MessageRole.assistant &&
                                        m.content.isNotEmpty
                                    ? () => _showPreview(context, contact, m)
                                    : null,
                                onCopy: m.content.isNotEmpty
                                    ? () async {
                                        await Clipboard.setData(
                                          ClipboardData(text: m.content),
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(context.l10n.copied),
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                                onReSave:
                                    m.role == MessageRole.assistant &&
                                        m.content.isNotEmpty
                                    ? () {
                                        notifier.reSaveMd(m.id);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              context.l10n.resaved(m.fileName ?? ''),
                                            ),
                                          ),
                                        );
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
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 80,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.sendAnythingTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.sendAnythingSubtitle,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _permBanner(
    BuildContext context, {
    required VoidCallback grant,
    required VoidCallback refresh,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.folder_shared_outlined, color: cs.onTertiaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.permissionNeedAllFiles,
              style: TextStyle(color: cs.onTertiaryContainer, fontSize: 12),
            ),
          ),
          FilledButton(onPressed: grant, child: Text(context.l10n.grant)),
          TextButton(onPressed: refresh, child: Text(context.l10n.granted)),
        ],
      ),
    );
  }

  Widget _noFolderBanner(BuildContext context, {required VoidCallback rebind}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.folder_off_outlined, color: cs.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.noteNoFolder,
              style: TextStyle(color: cs.onErrorContainer, fontSize: 12),
            ),
          ),
          FilledButton.tonal(
            onPressed: rebind,
            style: FilledButton.styleFrom(
              backgroundColor: cs.onErrorContainer,
              foregroundColor: cs.errorContainer,
            ),
            child: Text(context.l10n.bind),
          ),
        ],
      ),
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
          if (_recording) _recordingProgress(cs),
          if (_pendingImage != null || _pendingAudio != null) _pendingPreview(cs),
          Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              6,
              8,
              6 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: context.l10n.pickImage,
                  icon: _pickingImage
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: _pickingImage ? null : () => _pickImage(context),
                ),
                _recordButton(context, cs, contact),
                IconButton(
                  tooltip: context.l10n.expandEditor,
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
                      hintText: context.l10n.expandEditorHint,
                      filled: true,
                      fillColor: cs.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.primary,
                          ),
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

  Widget _recordingProgress(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: LinearProgressIndicator(
        value: _recordProgress.clamp(0, 1),
        minHeight: 4,
        borderRadius: BorderRadius.circular(99),
        backgroundColor: cs.surfaceContainerHighest,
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
          if (_pendingImage != null) ...[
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
          ],
          if (_pendingAudio != null) ...[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.graphic_eq, color: cs.onPrimaryContainer),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              [
                if (_pendingImage != null) _pendingImage!.filename,
                if (_pendingAudio != null)
                  '${_pendingAudio!.filename} · ${_formatDuration(_pendingAudio!.durationMs)}',
              ].join('  '),
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            iconSize: 18,
            onPressed: () => setState(() {
              _pendingImage = null;
              _pendingAudio = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _recordButton(BuildContext context, ColorScheme cs, Contact contact) {
    final disabled = _pickingImage || contact.folderPath == null || contact.folderPath!.isEmpty;
    final color = _recording ? cs.error : cs.onSurfaceVariant;
    return Tooltip(
      message: context.l10n.holdToRecord,
      child: Listener(
        onPointerDown: disabled
            ? null
            : (_) {
                _recordPressActive = true;
                unawaited(_startRecording(contact));
              },
        onPointerUp: disabled
            ? null
            : (_) {
                _recordPressActive = false;
                unawaited(_finishRecording(save: true));
              },
        onPointerCancel: disabled
            ? null
            : (_) {
                _recordPressActive = false;
                unawaited(_finishRecording(save: true));
              },
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Icon(
              _recording ? Icons.mic : Icons.mic_none_outlined,
              color: disabled ? cs.onSurface.withValues(alpha: 0.38) : color,
            ),
          ),
        ),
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
                  title: Text(context.l10n.pickFromGallery),
                  onTap: () async {
                    final r = await ImagePickerService.pickViaGallery();
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, r);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(context.l10n.takePhoto),
                  onTap: () async {
                    final r = await ImagePickerService.pickViaCamera();
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx, r);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: Text(context.l10n.pickFromFile),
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

  Future<void> _startRecording(Contact contact) async {
    if (_recording || contact.folderPath == null || contact.folderPath!.isEmpty) return;
    final ok = await _audioRecorder.hasPermission();
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.recordPermissionDenied)),
      );
      return;
    }
    try {
      await _audioRecorder.start(
        noteFolderPath: contact.folderPath!,
        contactName: contact.name,
      );
      if (!mounted) return;
      setState(() {
        _recording = true;
        _recordProgress = 0;
        _recordStartedAt = DateTime.now().millisecondsSinceEpoch;
      });
      if (!_recordPressActive) {
        unawaited(_finishRecording(save: true));
        return;
      }
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        final startedAt = _recordStartedAt;
        if (startedAt == null || !mounted) return;
        final elapsed = DateTime.now().millisecondsSinceEpoch - startedAt;
        final progress = elapsed / 30000;
        setState(() => _recordProgress = progress.clamp(0, 1));
        if (elapsed >= 30000) {
          _recordPressActive = false;
          unawaited(_finishRecording(save: true));
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.recordFailed)),
      );
    }
  }

  Future<void> _finishRecording({required bool save}) async {
    if (!_recording) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    setState(() {
      _recording = false;
      _recordProgress = 0;
      _recordStartedAt = null;
    });
    try {
      final audio = save ? await _audioRecorder.stop() : null;
      if (audio != null && mounted) {
        setState(() => _pendingAudio = audio);
      } else if (save && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.recordFailed)),
        );
      }
    } catch (_) {
      await _audioRecorder.cancel();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.recordFailed)),
      );
    }
  }

  String _formatDuration(int durationMs) {
    final seconds = (durationMs / 1000).ceil().clamp(0, 30);
    return '0:${seconds.toString().padLeft(2, '0')}';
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
                  tooltip: context.l10n.pickImage,
                  icon: _pickingImage
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: _pickingImage ? null : () => _pickImage(context),
                ),
                _recordButton(context, cs, contact),
                IconButton(
                  tooltip: context.l10n.collapse,
                  icon: const Icon(Icons.keyboard_hide_outlined),
                  onPressed: () {
                    _smallCtrl.text = _bigCtrl.text;
                    setState(() => _editing = false);
                  },
                ),
                Expanded(
                  child: Text(
                    context.l10n.editorCount(_bigCtrl.text.characters.length),
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                ),
                FilledButton.icon(
                  onPressed: sending ? null : () => _send(_bigCtrl.text),
                  icon: sending
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  label: Text(context.l10n.send),
                ),
              ],
            ),
          ),
        ),
        if (_recording) _recordingProgress(cs),
        if (_pendingImage != null || _pendingAudio != null) _pendingPreview(cs),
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
                hintText: context.l10n.editorHint,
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
                context.l10n.longEditorTip,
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
    final pendingAudio = _pendingAudio;
    if (trimmed.isEmpty && pending == null && pendingAudio == null) return;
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
      _pendingAudio = null;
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
    final audioInput = pendingAudio == null
        ? null
        : AudioInput(
            path: pendingAudio.path,
            filename: pendingAudio.filename,
            durationMs: pendingAudio.durationMs,
          );
    notifier.sendMessage(trimmed, imageInput, audioInput);
    _scrollToBottom(animated: false);
  }

  void _showPreview(BuildContext context, Contact contact, Message m) {
    final cs = Theme.of(context).colorScheme;
    final textColor = cs.onSurface;
    final subtleBg = cs.onSurface.withValues(alpha: 0.08);
    final subtleBorder = cs.onSurface.withValues(alpha: 0.24);
    final mono = TextStyle(
      color: textColor,
      fontSize: 13,
      height: 1.45,
      backgroundColor: subtleBg,
    );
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
                title: Text(m.fileName ?? context.l10n.preview),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    MarkdownBody(
                      data: m.content,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet.fromTheme(
                        Theme.of(context),
                      ).copyWith(
                        p: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          height: 1.45,
                        ),
                        h1: TextStyle(
                          color: textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        h2: TextStyle(
                          color: textColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        h3: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        strong: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                        ),
                        em: TextStyle(
                          color: textColor,
                          fontStyle: FontStyle.italic,
                        ),
                        a: TextStyle(color: textColor),
                        code: mono,
                        codeblockDecoration: BoxDecoration(
                          color: subtleBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        blockquote: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          height: 1.45,
                        ),
                        blockquoteDecoration: BoxDecoration(
                          color: subtleBg,
                          border: Border(
                            left: BorderSide(color: subtleBorder, width: 3),
                          ),
                        ),
                        horizontalRuleDecoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: textColor, width: 0.5),
                          ),
                        ),
                      ),
                    ),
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
    BuildContext context,
    WidgetRef ref,
    Contact contact,
    String id,
  ) {
    Future.microtask(() async {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      final ok = await showDialog<bool>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.deleteConversation),
          content: Text(context.l10n.confirmDeleteConversation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.delete),
            ),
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
        title: Text(context.l10n.clearChat),
        content: Text(context.l10n.confirmClearChat),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.clearChat),
          ),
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
  sortOrder: 0,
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
