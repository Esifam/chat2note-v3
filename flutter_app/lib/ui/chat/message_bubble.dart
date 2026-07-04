import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../domain/models.dart';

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
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final isUser = m.role == MessageRole.user;
    final cs = Theme.of(context).colorScheme;

    final bg = isUser ? cs.primary : cs.surfaceContainerHighest;
    final fg = isUser ? cs.onPrimary : cs.onSurface;

    final content = m.status == MessageStatus.sending
        ? _typing(cs)
        : (m.content.isEmpty && m.status == MessageStatus.error
            ? Text(m.error ?? '发生错误',
                style: TextStyle(color: cs.error))
            : _markdownBody(context, m.content, fg));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) _avatar(cs, '🤖'),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (m.imagePreview != null && isUser)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _dataUrlToBytes(m.imagePreview!),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                Container(
                  constraints: const BoxConstraints(maxWidth: 280),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft:
                          isUser ? const Radius.circular(16) : Radius.zero,
                      bottomRight:
                          isUser ? Radius.zero : const Radius.circular(16),
                    ),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: fg, fontSize: 14, height: 1.4),
                    child: content,
                  ),
                ),
                if (!isUser && m.status == MessageStatus.done) ...[
                  const SizedBox(height: 4),
                  _actionBar(context),
                ],
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _avatar(cs, '🧑'),
        ],
      ),
    );
  }

  Widget _avatar(ColorScheme cs, String emoji) {
    return CircleAvatar(
      backgroundColor: cs.surfaceContainerHighest,
      child: Text(emoji, style: const TextStyle(fontSize: 18)),
    );
  }

  Widget _typing(ColorScheme cs) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _Dot(delay: i * 200),
        );
      }),
    );
  }

  Widget _markdownBody(BuildContext context, String text, Color fg) {
    final md = MarkdownBody(
      data: text,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: TextStyle(color: fg, fontSize: 14, height: 1.4),
        h1: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.bold),
        h2: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.bold),
        h3: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.bold),
        code: TextStyle(color: fg, backgroundColor: fg.withValues(alpha: 0.08)),
        codeblockDecoration: BoxDecoration(
          color: fg.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
        ),
        blockquoteDecoration: BoxDecoration(
          color: fg.withValues(alpha: 0.06),
          border: Border(
            left: BorderSide(color: fg.withValues(alpha: 0.4), width: 3),
          ),
        ),
      ),
    );
    if (_expanded || text.length <= 600) {
      return md;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: OverflowBox(
            maxHeight: 240,
            alignment: Alignment.topLeft,
            child: md,
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _expanded = true),
          child: Text(
            '展开',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget btn(String label, IconData icon, VoidCallback cb,
        {bool danger = false}) {
      return TextButton.icon(
        onPressed: cb,
        icon: Icon(icon,
            size: 14, color: danger ? cs.error : cs.primary),
        label: Text(label,
            style: TextStyle(
                fontSize: 12, color: danger ? cs.error : cs.primary)),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
          minimumSize: const Size(0, 28),
        ),
      );
    }

    return Wrap(
      spacing: -8,
      runSpacing: -6,
      children: [
        if (widget.onPreview != null)
          btn('预览', Icons.visibility_outlined, widget.onPreview!),
        if (widget.onCopy != null)
          btn('复制', Icons.copy_outlined, widget.onCopy!),
        if (widget.onReSave != null)
          btn('重存', Icons.save_outlined, widget.onReSave!),
        if (widget.onRetry != null)
          btn('重试', Icons.refresh, widget.onRetry!),
        if (widget.onDelete != null)
          btn('删除', Icons.delete_outline, widget.onDelete!, danger: true),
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