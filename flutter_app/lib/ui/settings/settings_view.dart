import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/default_settings.dart';
import '../../services/openai_client.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  late TextEditingController _apiKey;
  late TextEditingController _baseUrl;
  late TextEditingController _model;
  late TextEditingController _maxTokens;
  late TextEditingController _systemPrompt;
  late double _temperature;
  String _theme = 'system';
  int _themeHue = 150;
  bool _saving = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(appNotifierProvider).settings;
    _apiKey = TextEditingController(text: s.apiKey);
    _baseUrl = TextEditingController(text: s.baseUrl);
    _model = TextEditingController(text: s.model);
    _maxTokens = TextEditingController(text: s.maxTokens.toString());
    _systemPrompt = TextEditingController(text: s.systemPrompt);
    _temperature = s.temperature;
    _theme = s.theme;
    _themeHue = s.themeHue;
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _baseUrl.dispose();
    _model.dispose();
    _maxTokens.dispose();
    _systemPrompt.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final notifier = ref.read(appNotifierProvider.notifier);
    await notifier.saveSettings(Settings(
      apiKey: _apiKey.text.trim(),
      baseUrl: _baseUrl.text.trim().isNotEmpty
          ? _baseUrl.text.trim()
          : defaultBaseUrl,
      model: _model.text.trim().isNotEmpty ? _model.text.trim() : defaultModel,
      maxTokens: int.tryParse(_maxTokens.text.trim()) ?? defaultMaxTokens,
      systemPrompt: _systemPrompt.text.trim().isNotEmpty
          ? _systemPrompt.text.trim()
          : defaultSystemPrompt,
      temperature: _temperature,
      theme: _theme,
      themeHue: _themeHue,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('设置已保存')));
      setState(() => _saving = false);
    }
  }

  Future<void> _testConnection() async {
    setState(() => _testing = true);
    try {
      final res = await callOpenAIClient(
        systemPrompt: 'You are a test echo.',
        message: 'ping',
        history: const <HistoryMsg>[],
        apiKey: _apiKey.text.trim(),
        baseUrl:
            _baseUrl.text.trim().isNotEmpty ? _baseUrl.text.trim() : defaultBaseUrl,
        model: _model.text.trim().isNotEmpty ? _model.text.trim() : defaultModel,
        temperature: 0.1,
        maxTokens: 32,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('连接成功 · ${res.substring(0, res.length > 40 ? 40 : res.length)}...')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('连接失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // ----- API 配置 -----
          _sectionCard(
            context,
            'AI 模型配置',
            cs.surfaceContainerHigh,
            children: [
              _textField(
                context,
                label: 'API Key',
                controller: _apiKey,
                obscure: true,
                hint: 'sk-...',
              ),
              _textField(
                context,
                label: 'Base URL',
                controller: _baseUrl,
                hint: defaultBaseUrl,
                kb: TextInputType.url,
              ),
              _textField(
                context,
                label: '模型名',
                controller: _model,
                hint: defaultModel,
              ),
              _textField(
                context,
                label: 'Max Tokens',
                controller: _maxTokens,
                kb: TextInputType.number,
                hint: '2048',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                child: Row(children: [
                  Text('Temperature',
                      style: Theme.of(context).textTheme.bodyMedium),
                  Expanded(
                    child: Slider(
                      min: 0,
                      max: 2,
                      divisions: 20,
                      value: _temperature,
                      label: _temperature.toStringAsFixed(2),
                      onChanged: (v) => setState(() => _temperature = v),
                    ),
                  ),
                  SizedBox(width: 48, child: Text(_temperature.toStringAsFixed(2))),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _systemPrompt,
                  minLines: 4,
                  maxLines: 12,
                  decoration: InputDecoration(
                    labelText: 'System Prompt',
                    filled: true,
                    fillColor: cs.surfaceContainerHighest,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                    hintText: defaultSystemPrompt,
                  ),
                ),
              ),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: const Text('保存设置'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _testConnection,
                    icon: _testing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.network_ping_outlined),
                    label: const Text('测试连接'),
                  ),
                ),
              ]),
            ],
          ),

          const SizedBox(height: 20),

          // ----- 主题 -----
          _sectionCard(context, '主题', cs.surfaceContainerHigh, children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('跟随系统')),
                  ButtonSegment(value: 'light', label: Text('浅色')),
                  ButtonSegment(value: 'dark', label: Text('深色')),
                ],
                selected: {_theme},
                onSelectionChanged: (s) => _applyTheme(s.first),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('主题主色', style: Theme.of(context).textTheme.bodyMedium),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: avatarHues.map((h) {
                  final selected = h == _themeHue;
                  return GestureDetector(
                    onTap: () => _applyThemeHue(h),
                    child: Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: HSVColor.fromAHSV(1.0, h.toDouble(), 0.55, 0.55).toColor(),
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
          ]),

          const SizedBox(height: 20),

          // ----- 关于 -----
          _sectionCard(context, '关于', cs.surfaceContainerHigh, children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Chat2note · Flutter 版'),
              subtitle: const Text('v1.0.0 · MVP'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('笔记保存位置'),
              subtitle: const Text('由用户在每个笔记中自选的文件夹'),
            ),
            ListTile(
              leading: const Icon(Icons.security_outlined),
              title: const Text('权限说明'),
              subtitle: const Text('需要「所有文件访问」以写入用户所选文件夹'),
              trailing: FilledButton.tonal(
                onPressed: () => ref
                    .read(appNotifierProvider.notifier)
                    .requestPermission(),
                child: const Text('去授权'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '基于 Flutter 3.44 + Material 3 重构',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  void _applyTheme(String t) {
    setState(() => _theme = t);
    _persistSettingsNow();
  }

  void _applyThemeHue(int h) {
    setState(() => _themeHue = h);
    _persistSettingsNow();
  }

  void _persistSettingsNow() {
    ref.read(appNotifierProvider.notifier).saveSettings(Settings(
          apiKey: _apiKey.text.trim(),
          baseUrl: _baseUrl.text.trim().isNotEmpty
              ? _baseUrl.text.trim()
              : defaultBaseUrl,
          model: _model.text.trim().isNotEmpty ? _model.text.trim() : defaultModel,
          maxTokens: int.tryParse(_maxTokens.text.trim()) ?? defaultMaxTokens,
          systemPrompt: _systemPrompt.text.trim().isNotEmpty
              ? _systemPrompt.text.trim()
              : defaultSystemPrompt,
          temperature: _temperature,
          theme: _theme,
          themeHue: _themeHue,
        ));
  }

  Widget _sectionCard(
    BuildContext context,
    String title,
    Color surface, {
    required List<Widget> children,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              border: Border(
                bottom: BorderSide(color: cs.outlineVariant, width: 0.5),
              ),
            ),
            child: Text(
              title,
              style: TextStyle(
                color: cs.onPrimaryContainer,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _textField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    String? hint,
    bool obscure = false,
    TextInputType? kb,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: cs.surfaceContainerHighest,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
        ),
        obscureText: obscure,
        keyboardType: kb,
      ),
    );
  }
}