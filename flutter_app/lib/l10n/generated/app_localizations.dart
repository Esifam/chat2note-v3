import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'Chat2note'**
  String get appTitle;

  /// No description provided for @loading.
  ///
  /// In zh, this message translates to:
  /// **'Chat2note · 加载中'**
  String get loading;

  /// No description provided for @tabAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get tabAll;

  /// No description provided for @tabSend.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get tabSend;

  /// No description provided for @tabSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get tabSettings;

  /// No description provided for @search.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get search;

  /// No description provided for @addNote.
  ///
  /// In zh, this message translates to:
  /// **'添加笔记'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In zh, this message translates to:
  /// **'编辑笔记'**
  String get editNote;

  /// No description provided for @noteName.
  ///
  /// In zh, this message translates to:
  /// **'笔记名称'**
  String get noteName;

  /// No description provided for @avatar.
  ///
  /// In zh, this message translates to:
  /// **'头像'**
  String get avatar;

  /// No description provided for @themeColor.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get themeColor;

  /// No description provided for @selectSaveFolder.
  ///
  /// In zh, this message translates to:
  /// **'点击选择保存文件夹'**
  String get selectSaveFolder;

  /// No description provided for @saveFolderSelected.
  ///
  /// In zh, this message translates to:
  /// **'保存文件夹已选择'**
  String get saveFolderSelected;

  /// No description provided for @setAsDefaultNote.
  ///
  /// In zh, this message translates to:
  /// **'设为默认笔记'**
  String get setAsDefaultNote;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @add.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get add;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @defaultBadge.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get defaultBadge;

  /// No description provided for @rebindFolder.
  ///
  /// In zh, this message translates to:
  /// **'重新绑定文件夹'**
  String get rebindFolder;

  /// No description provided for @deleteNote.
  ///
  /// In zh, this message translates to:
  /// **'删除笔记'**
  String get deleteNote;

  /// No description provided for @confirmDeleteNote.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」及其全部发送记录？'**
  String confirmDeleteNote(String name);

  /// No description provided for @allFilesPermissionTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要授予「所有文件访问」权限'**
  String get allFilesPermissionTitle;

  /// No description provided for @allFilesPermissionBody.
  ///
  /// In zh, this message translates to:
  /// **'笔记将保存到设备 Documents/<笔记名>/。'**
  String get allFilesPermissionBody;

  /// No description provided for @grant.
  ///
  /// In zh, this message translates to:
  /// **'授予'**
  String get grant;

  /// No description provided for @refreshGranted.
  ///
  /// In zh, this message translates to:
  /// **'已授权？刷新'**
  String get refreshGranted;

  /// No description provided for @notes.
  ///
  /// In zh, this message translates to:
  /// **'笔记'**
  String get notes;

  /// No description provided for @sendRecords.
  ///
  /// In zh, this message translates to:
  /// **'发送记录'**
  String get sendRecords;

  /// No description provided for @noMatchingSendRecords.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的发送记录'**
  String get noMatchingSendRecords;

  /// No description provided for @noMatchingNotes.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的笔记'**
  String get noMatchingNotes;

  /// No description provided for @noNotesYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有笔记'**
  String get noNotesYet;

  /// No description provided for @tryAnotherKeyword.
  ///
  /// In zh, this message translates to:
  /// **'试试换个关键词'**
  String get tryAnotherKeyword;

  /// No description provided for @tapAddToStart.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角「添加」开始'**
  String get tapAddToStart;

  /// No description provided for @searchNotes.
  ///
  /// In zh, this message translates to:
  /// **'搜索笔记'**
  String get searchNotes;

  /// No description provided for @searchNoteContent.
  ///
  /// In zh, this message translates to:
  /// **'搜索笔记内容...'**
  String get searchNoteContent;

  /// No description provided for @reboundTo.
  ///
  /// In zh, this message translates to:
  /// **'已重新绑定 {path}'**
  String reboundTo(String path);

  /// No description provided for @selectionCanceled.
  ///
  /// In zh, this message translates to:
  /// **'已取消选择'**
  String get selectionCanceled;

  /// No description provided for @enterNoteName.
  ///
  /// In zh, this message translates to:
  /// **'请输入笔记名称'**
  String get enterNoteName;

  /// No description provided for @selectFolderFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择保存文件夹'**
  String get selectFolderFirst;

  /// No description provided for @send.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get send;

  /// No description provided for @addNoteFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先在「全部」中添加笔记'**
  String get addNoteFirst;

  /// No description provided for @clearChat.
  ///
  /// In zh, this message translates to:
  /// **'清空聊天'**
  String get clearChat;

  /// No description provided for @reboundFolderDone.
  ///
  /// In zh, this message translates to:
  /// **'已重新绑定文件夹'**
  String get reboundFolderDone;

  /// No description provided for @copied.
  ///
  /// In zh, this message translates to:
  /// **'已复制内容'**
  String get copied;

  /// No description provided for @resaved.
  ///
  /// In zh, this message translates to:
  /// **'已重新保存 {name}'**
  String resaved(String name);

  /// No description provided for @sendAnythingTitle.
  ///
  /// In zh, this message translates to:
  /// **'发送任意文字或想法'**
  String get sendAnythingTitle;

  /// No description provided for @sendAnythingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 会自动整理为 Obsidian Markdown 笔记'**
  String get sendAnythingSubtitle;

  /// No description provided for @permissionNeedAllFiles.
  ///
  /// In zh, this message translates to:
  /// **'笔记保存需要「所有文件访问」权限'**
  String get permissionNeedAllFiles;

  /// No description provided for @granted.
  ///
  /// In zh, this message translates to:
  /// **'已授权'**
  String get granted;

  /// No description provided for @noteNoFolder.
  ///
  /// In zh, this message translates to:
  /// **'该笔记未绑定保存文件夹'**
  String get noteNoFolder;

  /// No description provided for @bind.
  ///
  /// In zh, this message translates to:
  /// **'绑定'**
  String get bind;

  /// No description provided for @pickImage.
  ///
  /// In zh, this message translates to:
  /// **'选择图片'**
  String get pickImage;

  /// No description provided for @pasteImage.
  ///
  /// In zh, this message translates to:
  /// **'粘贴图片'**
  String get pasteImage;

  /// No description provided for @holdToRecord.
  ///
  /// In zh, this message translates to:
  /// **'按住录音'**
  String get holdToRecord;

  /// No description provided for @recordPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'未获得麦克风权限'**
  String get recordPermissionDenied;

  /// No description provided for @recordFailed.
  ///
  /// In zh, this message translates to:
  /// **'录音失败'**
  String get recordFailed;

  /// No description provided for @audioAttachment.
  ///
  /// In zh, this message translates to:
  /// **'录音附件'**
  String get audioAttachment;

  /// No description provided for @expandEditor.
  ///
  /// In zh, this message translates to:
  /// **'展开编辑'**
  String get expandEditor;

  /// No description provided for @collapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get collapse;

  /// No description provided for @expandEditorHint.
  ///
  /// In zh, this message translates to:
  /// **'👈 展开编辑'**
  String get expandEditorHint;

  /// No description provided for @pickFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从图库选'**
  String get pickFromGallery;

  /// No description provided for @takePhoto.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get takePhoto;

  /// No description provided for @pickFromFile.
  ///
  /// In zh, this message translates to:
  /// **'从文件选'**
  String get pickFromFile;

  /// No description provided for @clipboardNoImage.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板里没有可用图片'**
  String get clipboardNoImage;

  /// No description provided for @editorCount.
  ///
  /// In zh, this message translates to:
  /// **'编辑（字数 {count}）'**
  String editorCount(int count);

  /// No description provided for @editorHint.
  ///
  /// In zh, this message translates to:
  /// **'在这里写下你的想法...'**
  String get editorHint;

  /// No description provided for @longEditorTip.
  ///
  /// In zh, this message translates to:
  /// **'提示：长篇内容编辑，回车换行'**
  String get longEditorTip;

  /// No description provided for @preview.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get preview;

  /// No description provided for @deleteConversation.
  ///
  /// In zh, this message translates to:
  /// **'删除该条对话'**
  String get deleteConversation;

  /// No description provided for @confirmDeleteConversation.
  ///
  /// In zh, this message translates to:
  /// **'确定删除这条消息及其对应的提问吗？'**
  String get confirmDeleteConversation;

  /// No description provided for @confirmClearChat.
  ///
  /// In zh, this message translates to:
  /// **'确定清空该笔记的全部发送记录？笔记文件不会被删除。'**
  String get confirmClearChat;

  /// No description provided for @expand.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get expand;

  /// No description provided for @copy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get copy;

  /// No description provided for @resave.
  ///
  /// In zh, this message translates to:
  /// **'重存'**
  String get resave;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @errorOccurred.
  ///
  /// In zh, this message translates to:
  /// **'发生错误'**
  String get errorOccurred;

  /// No description provided for @waitingForResponse.
  ///
  /// In zh, this message translates to:
  /// **'正在等待回传'**
  String get waitingForResponse;

  /// No description provided for @settings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get languageSystem;

  /// No description provided for @languageChinese.
  ///
  /// In zh, this message translates to:
  /// **'中文'**
  String get languageChinese;

  /// No description provided for @languageEnglish.
  ///
  /// In zh, this message translates to:
  /// **'英语'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In zh, this message translates to:
  /// **'法语'**
  String get languageFrench;

  /// No description provided for @languageRussian.
  ///
  /// In zh, this message translates to:
  /// **'俄语'**
  String get languageRussian;

  /// No description provided for @languageSpanish.
  ///
  /// In zh, this message translates to:
  /// **'西班牙语'**
  String get languageSpanish;

  /// No description provided for @languageJapanese.
  ///
  /// In zh, this message translates to:
  /// **'日语'**
  String get languageJapanese;

  /// No description provided for @apiConfig.
  ///
  /// In zh, this message translates to:
  /// **'AI 模型配置'**
  String get apiConfig;

  /// No description provided for @modelName.
  ///
  /// In zh, this message translates to:
  /// **'模型名'**
  String get modelName;

  /// No description provided for @apiExtraParams.
  ///
  /// In zh, this message translates to:
  /// **'自定义请求参数'**
  String get apiExtraParams;

  /// No description provided for @outputExtension.
  ///
  /// In zh, this message translates to:
  /// **'输出文件后缀'**
  String get outputExtension;

  /// No description provided for @saveSettings.
  ///
  /// In zh, this message translates to:
  /// **'保存设置'**
  String get saveSettings;

  /// No description provided for @testConnection.
  ///
  /// In zh, this message translates to:
  /// **'测试连接'**
  String get testConnection;

  /// No description provided for @theme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @primaryThemeColor.
  ///
  /// In zh, this message translates to:
  /// **'主题主色'**
  String get primaryThemeColor;

  /// No description provided for @fontScale.
  ///
  /// In zh, this message translates to:
  /// **'字体缩放'**
  String get fontScale;

  /// No description provided for @configJson.
  ///
  /// In zh, this message translates to:
  /// **'配置文件(JSON)'**
  String get configJson;

  /// No description provided for @collapseEdit.
  ///
  /// In zh, this message translates to:
  /// **'收起编辑'**
  String get collapseEdit;

  /// No description provided for @expandConfigJson.
  ///
  /// In zh, this message translates to:
  /// **'展开编辑配置文件 JSON'**
  String get expandConfigJson;

  /// No description provided for @jsonLoadHint.
  ///
  /// In zh, this message translates to:
  /// **'点击「读取当前」加载...'**
  String get jsonLoadHint;

  /// No description provided for @loadCurrent.
  ///
  /// In zh, this message translates to:
  /// **'读取当前'**
  String get loadCurrent;

  /// No description provided for @importFile.
  ///
  /// In zh, this message translates to:
  /// **'导入文件'**
  String get importFile;

  /// No description provided for @exportFile.
  ///
  /// In zh, this message translates to:
  /// **'导出文件'**
  String get exportFile;

  /// No description provided for @apply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get apply;

  /// No description provided for @about.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get about;

  /// No description provided for @flutterVersion.
  ///
  /// In zh, this message translates to:
  /// **'Chat2note · by · Flutter 3.44'**
  String get flutterVersion;

  /// No description provided for @downloadSite.
  ///
  /// In zh, this message translates to:
  /// **'下载地址'**
  String get downloadSite;

  /// No description provided for @downloadSiteBody.
  ///
  /// In zh, this message translates to:
  /// **'https://github.com/Esifam/chat2note-v3/releases'**
  String get downloadSiteBody;

  /// No description provided for @permissionInfo.
  ///
  /// In zh, this message translates to:
  /// **'权限说明'**
  String get permissionInfo;

  /// No description provided for @permissionInfoBody.
  ///
  /// In zh, this message translates to:
  /// **'需要「所有文件访问」以写入用户所选文件夹'**
  String get permissionInfoBody;

  /// No description provided for @goAuthorize.
  ///
  /// In zh, this message translates to:
  /// **'去授权'**
  String get goAuthorize;

  /// No description provided for @saySomething.
  ///
  /// In zh, this message translates to:
  /// **'Open ALL the boxes'**
  String get saySomething;

  /// No description provided for @storagePathUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法获取存储路径，请先授权「所有文件访问」'**
  String get storagePathUnavailable;

  /// No description provided for @exportedConfig.
  ///
  /// In zh, this message translates to:
  /// **'已导出到 Documents/chat2note-config.json'**
  String get exportedConfig;

  /// No description provided for @exportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导出失败：{error}'**
  String exportFailed(String error);

  /// No description provided for @jsonApplied.
  ///
  /// In zh, this message translates to:
  /// **'已应用 JSON 配置'**
  String get jsonApplied;

  /// No description provided for @parseFailed.
  ///
  /// In zh, this message translates to:
  /// **'解析失败：{error}'**
  String parseFailed(String error);

  /// No description provided for @settingsSaved.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存'**
  String get settingsSaved;

  /// No description provided for @connectionSuccess.
  ///
  /// In zh, this message translates to:
  /// **'连接成功 · {message}...'**
  String connectionSuccess(String message);

  /// No description provided for @connectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'连接失败：{error}'**
  String connectionFailed(String error);

  /// No description provided for @customConfig.
  ///
  /// In zh, this message translates to:
  /// **'自定义配置文件'**
  String get customConfig;

  /// No description provided for @clearConfig.
  ///
  /// In zh, this message translates to:
  /// **'清除配置文件'**
  String get clearConfig;

  /// No description provided for @boundTo.
  ///
  /// In zh, this message translates to:
  /// **'已绑定：{name}'**
  String boundTo(Object name);

  /// No description provided for @configCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除配置文件'**
  String get configCleared;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'es',
    'fr',
    'ja',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
