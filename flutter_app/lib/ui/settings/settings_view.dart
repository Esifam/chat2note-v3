import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/default_settings.dart';
import '../../l10n/l10n.dart';
import '../../services/note_writer.dart';
import '../../services/openai_client.dart';
import '../../state/app_state.dart';
import '../../state/providers.dart';
import '../../main.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  late TextEditingController _apiKey;
  late TextEditingController _baseUrl;
  late TextEditingController _model;
  late TextEditingController _apiExtraParams;
  late TextEditingController _outputExtension;
  late TextEditingController _maxTokens;
  late TextEditingController _systemPrompt;
  String _apiFormat = defaultApiFormat;
  late double _temperature;
  String _theme = 'system';
  int _themeHue = 150;
  double _fontScale = defaultFontScale;
  String _locale = defaultLocale;
  bool _saving = false;
  bool _testing = false;
  bool _jsonOpen = false;
  final _jsonCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = ref.read(appNotifierProvider).settings;
    _apiKey = TextEditingController(text: s.apiKey);
    _baseUrl = TextEditingController(text: s.baseUrl);
    _model = TextEditingController(text: s.model);
    _apiExtraParams = TextEditingController(text: s.apiExtraParams);
    _outputExtension = TextEditingController(text: s.outputExtension);
    _maxTokens = TextEditingController(text: s.maxTokens.toString());
    _systemPrompt = TextEditingController(text: s.systemPrompt);
    _apiFormat = s.apiFormat;
    _temperature = s.temperature;
    _theme = s.theme;
    _themeHue = s.themeHue;
    _fontScale = s.fontScale;
    _locale = s.locale;
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _baseUrl.dispose();
    _model.dispose();
    _apiExtraParams.dispose();
    _outputExtension.dispose();
    _maxTokens.dispose();
    _systemPrompt.dispose();
    _jsonCtrl.dispose();
    super.dispose();
  }

  // -------- JSON config editor --------

  String _settingsToJsonString() {
    final map = <String, dynamic>{
      'apiKey': _apiKey.text.trim(),
      'baseUrl': _baseUrl.text.trim().isEmpty
          ? defaultBaseUrl
          : _baseUrl.text.trim(),
      'model': _model.text.trim().isEmpty
          ? defaultModel
          : _model.text.trim(),
        'apiFormat': _apiFormat,
        'apiExtraParams': _apiExtraParams.text.trim(),
        'outputExtension': _outputExtension.text.trim().isEmpty
          ? defaultOutputExtension
          : _outputExtension.text.trim(),
      'maxTokens': int.tryParse(_maxTokens.text.trim()) ?? defaultMaxTokens,
      'systemPrompt': _systemPrompt.text.trim().isEmpty
          ? defaultSystemPrompt
          : _systemPrompt.text.trim(),
      'temperature': _temperature,
      'theme': _theme,
      'themeHue': _themeHue,
      'fontScale': _fontScale,
      'locale': _locale,
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  Future<void> _loadJsonFromCurrent() async {
    _jsonCtrl.text = _settingsToJsonString();
    setState(() {});
  }

  Future<void> _loadJsonFromFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    _jsonCtrl.text = content;
    setState(() {});
  }

  Future<void> _exportJsonToFile() async {
    final root = await PermissionService.getExternalStoragePath();
    if (root == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.storagePathUnavailable)),
        );
      }
      return;
    }
    try {
      final text = _jsonCtrl.text.isEmpty
          ? _settingsToJsonString()
          : _jsonCtrl.text;
      final bytes = utf8.encode(text);
      await NoteWriter.writeBytes(
        folderPath: '$root/Documents',
        filename: 'chat2note-config.json',
        bytes: bytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.exportedConfig)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.exportFailed('$e'))));
      }
    }
  }

  Future<void> _applyJson() async {
    if (_jsonCtrl.text.trim().isEmpty) return;
    try {
      final map = jsonDecode(_jsonCtrl.text) as Map<String, dynamic>;
      final notifier = ref.read(appNotifierProvider.notifier);
      await notifier.saveSettings(Settings(
        apiKey: (map['apiKey'] as String?) ?? _apiKey.text.trim(),
        baseUrl: (map['baseUrl'] as String?) ?? defaultBaseUrl,
        model: (map['model'] as String?) ?? defaultModel,
        apiFormat: (map['apiFormat'] as String?) ?? defaultApiFormat,
        apiExtraParams:
            (map['apiExtraParams'] as String?) ?? defaultApiExtraParams,
        outputExtension:
          (map['outputExtension'] as String?) ?? defaultOutputExtension,
        maxTokens: (map['maxTokens'] as num?)?.toInt() ?? defaultMaxTokens,
        systemPrompt:
            (map['systemPrompt'] as String?) ?? defaultSystemPrompt,
        temperature:
            (map['temperature'] as num?)?.toDouble() ?? defaultTemperature,
        theme: (map['theme'] as String?) ?? 'system',
        themeHue: (map['themeHue'] as num?)?.toInt() ?? defaultThemeHue,
        fontScale: (map['fontScale'] as num?)?.toDouble() ?? defaultFontScale,
        locale: (map['locale'] as String?) ?? defaultLocale,
      ));
      // Sync local controllers with new values.
      final s = ref.read(appNotifierProvider).settings;
      _apiKey.text = s.apiKey;
      _baseUrl.text = s.baseUrl;
      _model.text = s.model;
      _apiExtraParams.text = s.apiExtraParams;
      _outputExtension.text = s.outputExtension;
      _maxTokens.text = s.maxTokens.toString();
      _systemPrompt.text = s.systemPrompt;
      setState(() {
        _apiFormat = s.apiFormat;
        _temperature = s.temperature;
        _theme = s.theme;
        _themeHue = s.themeHue;
        _fontScale = s.fontScale;
        _locale = s.locale;
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.jsonApplied)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.parseFailed('$e'))));
      }
    }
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
        apiFormat: _apiFormat,
        apiExtraParams: _apiExtraParams.text.trim(),
        outputExtension: _outputExtension.text.trim().isNotEmpty
          ? _outputExtension.text.trim()
          : defaultOutputExtension,
      maxTokens: int.tryParse(_maxTokens.text.trim()) ?? defaultMaxTokens,
      systemPrompt: _systemPrompt.text.trim().isNotEmpty
          ? _systemPrompt.text.trim()
          : defaultSystemPrompt,
      temperature: _temperature,
      theme: _theme,
      themeHue: _themeHue,
      fontScale: _fontScale,
      locale: _locale,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.settingsSaved)));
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
        apiFormat: _apiFormat,
        apiExtraParams: _apiExtraParams.text.trim(),
        temperature: 0.1,
        maxTokens: 32,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.connectionSuccess(
                res.substring(0, res.length > 40 ? 40 : res.length),
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.connectionFailed('$e'))));
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // ----- API -----
          _sectionCard(
            context,
            l10n.apiConfig,
            cs.surfaceContainer,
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
                label: l10n.modelName,
                controller: _model,
                hint: defaultModel,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'openai', label: Text('OpenAI')),
                    ButtonSegment(value: 'anthropic', label: Text('Anthropic')),
                  ],
                  selected: {_apiFormat},
                  onSelectionChanged: (s) => setState(() => _apiFormat = s.first),
                ),
              ),
              _textField(
                context,
                label: l10n.outputExtension,
                controller: _outputExtension,
                hint: defaultOutputExtension,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _apiExtraParams,
                  minLines: 3,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: InputDecoration(
                    labelText: l10n.apiExtraParams,
                    filled: true,
                    fillColor: cs.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    hintText: 'stream=True,\nthinking.type: "disabled"',
                  ),
                ),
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
                    label: Text(l10n.saveSettings),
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
                    label: Text(l10n.testConnection),
                  ),
                ),
              ]),
            ],
          ),

          const SizedBox(height: 20),

          // ----- Language -----
          _sectionCard(context, l10n.language, cs.surfaceContainer, children: [
            DropdownButtonFormField<String>(
              initialValue: _locale,
              decoration: InputDecoration(
                // labelText: l10n.language,
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              items: [
                DropdownMenuItem(value: 'system', child: Text(l10n.languageSystem)),
                DropdownMenuItem(value: 'zh', child: Text(l10n.languageChinese)),
                DropdownMenuItem(value: 'en', child: Text(l10n.languageEnglish)),
                DropdownMenuItem(value: 'fr', child: Text(l10n.languageFrench)),
                DropdownMenuItem(value: 'ru', child: Text(l10n.languageRussian)),
                DropdownMenuItem(value: 'es', child: Text(l10n.languageSpanish)),
                DropdownMenuItem(value: 'ja', child: Text(l10n.languageJapanese)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _locale = v);
                _persistSettingsNow();
              },
            ),
          ]),

          const SizedBox(height: 20),

          // ----- Theme -----
          _sectionCard(context, l10n.theme, cs.surfaceContainer, children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'system', label: Text(l10n.themeSystem)),
                  ButtonSegment(value: 'light', label: Text(l10n.themeLight)),
                  ButtonSegment(value: 'dark', label: Text(l10n.themeDark)),
                ],
                selected: {_theme},
                onSelectionChanged: (s) => _applyTheme(s.first),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(l10n.primaryThemeColor,
                  style: Theme.of(context).textTheme.bodyMedium),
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
                        color: HSVColor.fromAHSV(1.0, h.toDouble(), 0.35, 0.45).toColor(),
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
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Row(children: [
                Text(l10n.fontScale,
                    style: Theme.of(context).textTheme.bodyMedium),
                Expanded(
                  child: Slider(
                    min: 0.85,
                    max: 1.35,
                    divisions: 10,
                    value: _fontScale.clamp(0.85, 1.35),
                    label: '${(_fontScale * 100).round()}%',
                    onChanged: (v) {
                      setState(() => _fontScale = v);
                      _persistSettingsNow();
                    },
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text('${(_fontScale * 100).round()}%'),
                ),
              ]),
            ),
          ]),

          const SizedBox(height: 20),

          // ----- Config JSON -----
          _sectionCard(context, l10n.configJson, cs.surfaceContainer,
              children: [
                InkWell(
                  onTap: () {
                    if (!_jsonOpen) _loadJsonFromCurrent();
                    setState(() => _jsonOpen = !_jsonOpen);
                  },
                  child: Row(
                    children: [
                      Icon(_jsonOpen
                          ? Icons.expand_less
                          : Icons.expand_more),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _jsonOpen ? l10n.collapseEdit : l10n.expandConfigJson,
                          style: TextStyle(
                              color: cs.onSurface, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_jsonOpen) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _jsonCtrl,
                    minLines: 6,
                    maxLines: 20,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: cs.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      hintText: l10n.jsonLoadHint,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _loadJsonFromCurrent,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.loadCurrent),
                      ),
                      OutlinedButton.icon(
                        onPressed: _loadJsonFromFile,
                        icon: const Icon(Icons.file_open_outlined, size: 18),
                        label: Text(l10n.importFile),
                      ),
                      OutlinedButton.icon(
                        onPressed: _exportJsonToFile,
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: Text(l10n.exportFile),
                      ),
                      FilledButton.icon(
                        onPressed: _applyJson,
                        icon: const Icon(Icons.check, size: 18),
                        label: Text(l10n.apply),
                      ),
                    ],
                  ),
                ],
              ]),

          const SizedBox(height: 20),

          // ----- About -----
          _sectionCard(context, l10n.about, cs.surfaceContainer, children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.flutterVersion),
              subtitle: const Text(version),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.downloadSite),
              subtitle: Text(l10n.downloadSiteBody),
              onTap: () async {
                final url = Uri.parse(l10n.downloadSiteBody);
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.security_outlined),
              title: Text(l10n.permissionInfo),
              subtitle: Text(l10n.permissionInfoBody),
              trailing: FilledButton.tonal(
                onPressed: () => ref
                    .read(appNotifierProvider.notifier)
                    .requestPermission(),
                child: Text(l10n.goAuthorize),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                l10n.saySomething,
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
            apiFormat: _apiFormat,
            apiExtraParams: _apiExtraParams.text.trim(),
            outputExtension: _outputExtension.text.trim().isNotEmpty
              ? _outputExtension.text.trim()
              : defaultOutputExtension,
          maxTokens: int.tryParse(_maxTokens.text.trim()) ?? defaultMaxTokens,
          systemPrompt: _systemPrompt.text.trim().isNotEmpty
              ? _systemPrompt.text.trim()
              : defaultSystemPrompt,
          temperature: _temperature,
          theme: _theme,
          themeHue: _themeHue,
          fontScale: _fontScale,
          locale: _locale,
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
