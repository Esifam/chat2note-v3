// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · 加载中';

  @override
  String get tabAll => '全部';

  @override
  String get tabSend => '发送';

  @override
  String get tabSettings => '设置';

  @override
  String get search => '搜索';

  @override
  String get addNote => '添加笔记';

  @override
  String get editNote => '编辑笔记';

  @override
  String get noteName => '笔记名称';

  @override
  String get avatar => '头像';

  @override
  String get themeColor => '主题色';

  @override
  String get selectSaveFolder => '点击选择保存文件夹';

  @override
  String get saveFolderSelected => '保存文件夹已选择';

  @override
  String get setAsDefaultNote => '设为默认笔记';

  @override
  String get cancel => '取消';

  @override
  String get add => '添加';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get defaultBadge => '默认';

  @override
  String get rebindFolder => '重新绑定文件夹';

  @override
  String get deleteNote => '删除笔记';

  @override
  String confirmDeleteNote(String name) {
    return '确定删除「$name」及其全部发送记录？';
  }

  @override
  String get allFilesPermissionTitle => '需要授予「所有文件访问」权限';

  @override
  String get allFilesPermissionBody => '笔记将保存到设备 Documents/<笔记名>/。';

  @override
  String get grant => '授予';

  @override
  String get refreshGranted => '已授权？刷新';

  @override
  String get notes => '笔记';

  @override
  String get sendRecords => '发送记录';

  @override
  String get noMatchingSendRecords => '没有匹配的发送记录';

  @override
  String get noMatchingNotes => '没有匹配的笔记';

  @override
  String get noNotesYet => '还没有笔记';

  @override
  String get tryAnotherKeyword => '试试换个关键词';

  @override
  String get tapAddToStart => '点击右下角「添加」开始';

  @override
  String get searchNotes => '搜索笔记';

  @override
  String get searchNoteContent => '搜索笔记内容...';

  @override
  String reboundTo(String path) {
    return '已重新绑定 $path';
  }

  @override
  String get selectionCanceled => '已取消选择';

  @override
  String get enterNoteName => '请输入笔记名称';

  @override
  String get selectFolderFirst => '请先选择保存文件夹';

  @override
  String get send => '发送';

  @override
  String get addNoteFirst => '请先在「全部」中添加笔记';

  @override
  String get clearChat => '清空聊天';

  @override
  String get reboundFolderDone => '已重新绑定文件夹';

  @override
  String get copied => '已复制内容';

  @override
  String resaved(String name) {
    return '已重新保存 $name';
  }

  @override
  String get sendAnythingTitle => '发送任意文字或想法';

  @override
  String get sendAnythingSubtitle => 'AI 会自动整理为 Obsidian Markdown 笔记';

  @override
  String get permissionNeedAllFiles => '笔记保存需要「所有文件访问」权限';

  @override
  String get granted => '已授权';

  @override
  String get noteNoFolder => '该笔记未绑定保存文件夹';

  @override
  String get bind => '绑定';

  @override
  String get pickImage => '选择图片';

  @override
  String get pasteImage => '粘贴图片';

  @override
  String get holdToRecord => '按住录音';

  @override
  String get recordPermissionDenied => '未获得麦克风权限';

  @override
  String get recordFailed => '录音失败';

  @override
  String get audioAttachment => '录音附件';

  @override
  String get expandEditor => '展开编辑';

  @override
  String get collapse => '收起';

  @override
  String get expandEditorHint => '👈 展开编辑';

  @override
  String get pickFromGallery => '从图库选';

  @override
  String get takePhoto => '拍照';

  @override
  String get pickFromFile => '从文件选';

  @override
  String get clipboardNoImage => '剪贴板里没有可用图片';

  @override
  String editorCount(int count) {
    return '编辑（字数 $count）';
  }

  @override
  String get editorHint => '在这里写下你的想法...';

  @override
  String get longEditorTip => '提示：长篇内容编辑，回车换行';

  @override
  String get preview => '预览';

  @override
  String get deleteConversation => '删除该条对话';

  @override
  String get confirmDeleteConversation => '确定删除这条消息及其对应的提问吗？';

  @override
  String get confirmClearChat => '确定清空该笔记的全部发送记录？笔记文件不会被删除。';

  @override
  String get expand => '展开';

  @override
  String get copy => '复制';

  @override
  String get resave => '重存';

  @override
  String get retry => '重试';

  @override
  String get errorOccurred => '发生错误';

  @override
  String get waitingForResponse => '正在等待回传';

  @override
  String get settings => '设置';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '系统';

  @override
  String get languageChinese => '中文';

  @override
  String get languageEnglish => '英语';

  @override
  String get languageFrench => '法语';

  @override
  String get languageRussian => '俄语';

  @override
  String get languageSpanish => '西班牙语';

  @override
  String get languageJapanese => '日语';

  @override
  String get apiConfig => 'AI 模型配置';

  @override
  String get modelName => '模型名';

  @override
  String get apiExtraParams => '自定义请求参数';

  @override
  String get outputExtension => '输出文件后缀';

  @override
  String get saveSettings => '保存设置';

  @override
  String get testConnection => '测试连接';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get primaryThemeColor => '主题主色';

  @override
  String get fontScale => '字体缩放';

  @override
  String get configJson => '配置文件(JSON)';

  @override
  String get collapseEdit => '收起编辑';

  @override
  String get expandConfigJson => '展开编辑配置文件 JSON';

  @override
  String get jsonLoadHint => '点击「读取当前」加载...';

  @override
  String get loadCurrent => '读取当前';

  @override
  String get importFile => '导入文件';

  @override
  String get exportFile => '导出文件';

  @override
  String get apply => '应用';

  @override
  String get about => '关于';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => '下载地址';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => '权限说明';

  @override
  String get permissionInfoBody => '需要「所有文件访问」以写入用户所选文件夹';

  @override
  String get goAuthorize => '去授权';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable => '无法获取存储路径，请先授权「所有文件访问」';

  @override
  String get exportedConfig => '已导出到 Documents/chat2note-config.json';

  @override
  String exportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get jsonApplied => '已应用 JSON 配置';

  @override
  String parseFailed(String error) {
    return '解析失败：$error';
  }

  @override
  String get settingsSaved => '设置已保存';

  @override
  String connectionSuccess(String message) {
    return '连接成功 · $message...';
  }

  @override
  String connectionFailed(String error) {
    return '连接失败：$error';
  }

  @override
  String get customConfig => '自定义配置文件';

  @override
  String get clearConfig => '清除配置文件';

  @override
  String boundTo(Object name) {
    return '已绑定：$name';
  }

  @override
  String get configCleared => '已清除配置文件';
}
