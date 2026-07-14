import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../l10n/l10n.dart';

class MessageBubble extends StatefulWidget {
  final Message message;
  final VoidCallback? onPreview;
  final VoidCallback? onCopy;
  final VoidCallback? onReSave;
  final VoidCallback? onRetry;
  final VoidCallback? onDelete;

  const MessageBubble({
    super.key,
    required this.message,
    this.onPreview,
    this.onCopy,
    this.onReSave,
    this.onRetry,
    this.onDelete,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  static const double _collapsedPreviewHeight = 72;

  bool _expanded = false;

  @override
  void didUpdateWidget(covariant MessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message.id != widget.message.id) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final isUser = m.role == MessageRole.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final bg = isUser
        ? (isDark ? const Color(0xFF2F2F2F) : cs.primary)
        : cs.surfaceContainerHighest;
    final fg = isUser ? (isDark ? Colors.white : cs.onPrimary) : cs.onSurface;
    final selectionColor = isUser && isDark
        ? const Color(0xFFBDBDBD).withValues(alpha: 0.42)
        : null;
    final l10n = context.l10n;

    final content = m.status == MessageStatus.sending
        ? _typing(cs, l10n.waitingForResponse)
        : (m.content.isEmpty && m.status == MessageStatus.error)
        ? Text(m.error ?? l10n.errorOccurred, style: TextStyle(color: cs.error))
        : _messageContent(context, m, fg, selectionColor);

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: isUser
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            if (!isUser) _avatar(cs, '✨'),
            if (!isUser) const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser
                            ? const Radius.circular(16)
                            : Radius.zero,
                        bottomRight: isUser
                            ? Radius.zero
                            : const Radius.circular(16),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: fg, fontSize: 14, height: 1.4),
                      child: content,
                    ),
                  ),
                  if (!isUser &&
                      (m.status == MessageStatus.done ||
                          m.status == MessageStatus.error)) ...[
                    const SizedBox(height: 4),
                    _actionBar(context),
                  ],
                ],
              ),
            ),
            if (isUser) const SizedBox(width: 8),
            if (isUser) _avatar(cs, '✍️'),
          ],
        ),
      ),
    );
  }

  Widget _avatar(ColorScheme cs, String label) {
    return CircleAvatar(
      backgroundColor: cs.surfaceContainerHighest,
      child: Text(label, style: const TextStyle(fontSize: 18)),
    );
  }

  Widget _typing(ColorScheme cs, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 6),
        ...List.generate(3, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _Dot(delay: i * 200),
          );
        }),
      ],
    );
  }

  Widget _messageContent(
    BuildContext context,
    Message message,
    Color fg,
    Color? selectionColor,
  ) {
    final collapsed = _shouldCollapse(message);
    if (collapsed) {
      return _collapsedContent(message, fg);
    }

    final text = message.content;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.imagePreview != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              _dataUrlToBytes(message.imagePreview!),
              width: double.infinity,
              height: 160,
              fit: BoxFit.cover,
            ),
          ),
          if (text.trim().isNotEmpty) const SizedBox(height: 8),
        ],
        if (message.audioPath != null) ...[
          _audioAttachment(context, message, fg),
          if (text.trim().isNotEmpty) const SizedBox(height: 8),
        ],
        if (text.trim().isNotEmpty)
          Theme(
            data: _selectionTheme(context, fg, selectionColor),
            child: SelectableText(
              text,
              style: TextStyle(color: fg, fontSize: 14, height: 1.4),
            ),
          ),
      ],
    );
    return body;
  }

  ThemeData _selectionTheme(
    BuildContext context,
    Color fg,
    Color? fixedSelectionColor,
  ) {
    final selection =
        fixedSelectionColor ??
        fg.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.38 : 0.26,
        );
    return Theme.of(context).copyWith(
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: fg,
        selectionColor: selection,
        selectionHandleColor: fg,
      ),
    );
  }

  bool _shouldCollapse(Message message) {
    return !_expanded &&
        (message.content.trim().isNotEmpty ||
            message.imagePreview != null ||
            message.audioPath != null);
  }

  Widget _collapsedContent(Message message, Color fg) {
    final text = message.content.trimRight();
    final hasImage = message.imagePreview != null;
    final hasAudio = message.audioPath != null;
    final hasText = text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _collapsedPreviewHeight,
          child: ClipRect(
            child: hasImage
                ? _collapsedImagePreview(message, text, fg, hasText)
                : hasAudio
                ? _collapsedAudioPreview(context, message, text, fg, hasText)
                : Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      text,
                      maxLines: 3,
                      overflow: TextOverflow.fade,
                      style: TextStyle(color: fg, fontSize: 14, height: 1.4),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => setState(() => _expanded = true),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: fg,
          ),
          child: Text(context.l10n.expand),
        ),
      ],
    );
  }

  Widget _collapsedAudioPreview(
    BuildContext context,
    Message message,
    String text,
    Color fg,
    bool hasText,
  ) {
    if (!hasText) return _audioAttachment(context, message, fg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _audioAttachment(context, message, fg),
        const SizedBox(height: 6),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.fade,
          style: TextStyle(color: fg, fontSize: 14, height: 1.4),
        ),
      ],
    );
  }

  Widget _audioAttachment(BuildContext context, Message message, Color fg) {
    final duration = message.audioDurationMs == null
        ? ''
        : ' · ${_formatDuration(message.audioDurationMs!)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.graphic_eq, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${message.audioPath?.split('/').last ?? context.l10n.audioAttachment}$duration',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 13, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _collapsedImagePreview(
    Message message,
    String text,
    Color fg,
    bool hasText,
  ) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.memory(
        _dataUrlToBytes(message.imagePreview!),
        width: hasText ? _collapsedPreviewHeight : double.infinity,
        height: _collapsedPreviewHeight,
        fit: BoxFit.cover,
      ),
    );

    if (!hasText) return image;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _collapsedPreviewHeight,
          height: _collapsedPreviewHeight,
          child: image,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.fade,
            style: TextStyle(color: fg, fontSize: 14, height: 1.4),
          ),
        ),
      ],
    );
  }

  Widget _actionBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget btn(
      String label,
      IconData icon,
      VoidCallback cb, {
      bool danger = false,
    }) {
      return TextButton.icon(
        onPressed: cb,
        icon: Icon(icon, size: 14, color: danger ? cs.error : cs.primary),
        label: Text(
          label,
          style: TextStyle(fontSize: 12, color: danger ? cs.error : cs.primary),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
          minimumSize: const Size(0, 14),
        ),
      );
    }

    return Wrap(
      spacing: -8,
      runSpacing: -6,
      children: [
        if (widget.onPreview != null)
          btn(
            context.l10n.preview,
            Icons.visibility_outlined,
            widget.onPreview!,
          ),
        if (widget.onCopy != null)
          btn(context.l10n.copy, Icons.copy_outlined, widget.onCopy!),
        if (widget.onReSave != null)
          btn(context.l10n.resave, Icons.save_outlined, widget.onReSave!),
        if (widget.onRetry != null)
          btn(context.l10n.retry, Icons.refresh, widget.onRetry!),
        if (widget.onDelete != null)
          btn(
            context.l10n.delete,
            Icons.delete_outline,
            widget.onDelete!,
            danger: true,
          ),
      ],
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _c,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

Uint8List _dataUrlToBytes(String dataUrl) {
  final comma = dataUrl.indexOf(',');
  final b64 = comma >= 0 ? dataUrl.substring(comma + 1) : dataUrl;
  try {
    return base64Decode(b64);
  } catch (_) {
    return Uint8List(0);
  }
}

String _formatDuration(int durationMs) {
  final seconds = (durationMs / 1000).ceil().clamp(0, 30);
  return '0:${seconds.toString().padLeft(2, '0')}';
}
