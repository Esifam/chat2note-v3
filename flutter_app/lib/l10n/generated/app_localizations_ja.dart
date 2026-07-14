// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · 読み込み中';

  @override
  String get tabAll => 'すべて';

  @override
  String get tabSend => '送信';

  @override
  String get tabSettings => '設定';

  @override
  String get search => '検索';

  @override
  String get addNote => 'ノートを追加';

  @override
  String get editNote => 'ノートを編集';

  @override
  String get noteName => 'ノート名';

  @override
  String get avatar => 'アイコン';

  @override
  String get themeColor => 'テーマ色';

  @override
  String get selectSaveFolder => '保存フォルダを選択';

  @override
  String get saveFolderSelected => '保存フォルダを選択済み';

  @override
  String get setAsDefaultNote => '既定のノートにする';

  @override
  String get cancel => 'キャンセル';

  @override
  String get add => '追加';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get defaultBadge => '既定';

  @override
  String get rebindFolder => 'フォルダを再設定';

  @override
  String get deleteNote => 'ノートを削除';

  @override
  String confirmDeleteNote(String name) {
    return '「$name」とすべての送信記録を削除しますか？';
  }

  @override
  String get allFilesPermissionTitle => 'すべてのファイルへのアクセスが必要です';

  @override
  String get allFilesPermissionBody => 'ノートは端末の Documents/<ノート名>/ に保存されます。';

  @override
  String get grant => '許可';

  @override
  String get refreshGranted => '許可済み？更新';

  @override
  String get notes => 'ノート';

  @override
  String get sendRecords => '送信記録';

  @override
  String get noMatchingSendRecords => '一致する送信記録はありません';

  @override
  String get noMatchingNotes => '一致するノートはありません';

  @override
  String get noNotesYet => 'ノートはまだありません';

  @override
  String get tryAnotherKeyword => '別のキーワードを試してください';

  @override
  String get tapAddToStart => '右下の追加をタップして開始';

  @override
  String get searchNotes => 'ノートを検索';

  @override
  String get searchNoteContent => 'ノート内容を検索...';

  @override
  String reboundTo(String path) {
    return '$path に再設定しました';
  }

  @override
  String get selectionCanceled => '選択をキャンセルしました';

  @override
  String get enterNoteName => 'ノート名を入力してください';

  @override
  String get selectFolderFirst => '先に保存フォルダを選択してください';

  @override
  String get send => '送信';

  @override
  String get addNoteFirst => '先に「すべて」でノートを追加してください';

  @override
  String get clearChat => 'チャットを消去';

  @override
  String get reboundFolderDone => 'フォルダを再設定しました';

  @override
  String get copied => 'コピーしました';

  @override
  String resaved(String name) {
    return '再保存しました: $name';
  }

  @override
  String get sendAnythingTitle => 'テキストやアイデアを送信';

  @override
  String get sendAnythingSubtitle => 'AI が Obsidian Markdown ノートに整理します';

  @override
  String get permissionNeedAllFiles => 'ノート保存にはすべてのファイルへのアクセスが必要です';

  @override
  String get granted => '許可済み';

  @override
  String get noteNoFolder => 'このノートには保存フォルダが設定されていません';

  @override
  String get bind => '設定';

  @override
  String get pickImage => '画像を選択';

  @override
  String get pasteImage => '画像を貼り付け';

  @override
  String get holdToRecord => '長押しで録音';

  @override
  String get recordPermissionDenied => 'マイクの権限が許可されていません';

  @override
  String get recordFailed => '録音に失敗しました';

  @override
  String get audioAttachment => '音声添付';

  @override
  String get expandEditor => 'エディタを開く';

  @override
  String get collapse => '閉じる';

  @override
  String get expandEditorHint => '👈 エディタを開く';

  @override
  String get pickFromGallery => 'ギャラリーから選択';

  @override
  String get takePhoto => '写真を撮る';

  @override
  String get pickFromFile => 'ファイルから選択';

  @override
  String get clipboardNoImage => 'クリップボードに使用できる画像がありません';

  @override
  String editorCount(int count) {
    return 'エディタ（$count文字）';
  }

  @override
  String get editorHint => 'ここに考えを書いてください...';

  @override
  String get longEditorTip => 'ヒント：長文では Enter で改行できます';

  @override
  String get preview => 'プレビュー';

  @override
  String get deleteConversation => 'この会話を削除';

  @override
  String get confirmDeleteConversation => 'このメッセージと対応する質問を削除しますか？';

  @override
  String get confirmClearChat => 'このノートの送信記録をすべて消去しますか？ノートファイルは削除されません。';

  @override
  String get expand => '展開';

  @override
  String get copy => 'コピー';

  @override
  String get resave => '再保存';

  @override
  String get retry => '再試行';

  @override
  String get errorOccurred => 'エラーが発生しました';

  @override
  String get waitingForResponse => '応答を待っています';

  @override
  String get settings => '設定';

  @override
  String get language => '言語';

  @override
  String get languageSystem => 'システムに従う';

  @override
  String get languageChinese => '中国語';

  @override
  String get languageEnglish => '英語';

  @override
  String get languageFrench => 'フランス語';

  @override
  String get languageRussian => 'ロシア語';

  @override
  String get languageSpanish => 'スペイン語';

  @override
  String get languageJapanese => '日本語';

  @override
  String get apiConfig => 'AI モデル設定';

  @override
  String get modelName => 'モデル名';

  @override
  String get apiExtraParams => 'カスタムリクエストパラメータ';

  @override
  String get outputExtension => '出力ファイル拡張子';

  @override
  String get saveSettings => '設定を保存';

  @override
  String get testConnection => '接続テスト';

  @override
  String get theme => 'テーマ';

  @override
  String get themeSystem => 'システムに従う';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get primaryThemeColor => 'メインカラー';

  @override
  String get fontScale => '文字サイズ';

  @override
  String get configJson => '設定ファイル(JSON)';

  @override
  String get collapseEdit => '編集を閉じる';

  @override
  String get expandConfigJson => 'JSON を編集';

  @override
  String get jsonLoadHint => '現在値を読み込んでください...';

  @override
  String get loadCurrent => '現在値を読み込む';

  @override
  String get importFile => 'インポート';

  @override
  String get exportFile => 'エクスポート';

  @override
  String get apply => '適用';

  @override
  String get about => '情報';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => 'Latest release';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => '権限について';

  @override
  String get permissionInfoBody => '選択したフォルダへ書き込むにはすべてのファイルへのアクセスが必要です';

  @override
  String get goAuthorize => '許可へ';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable =>
      '保存パスを取得できません。先にすべてのファイルへのアクセスを許可してください。';

  @override
  String get exportedConfig => 'Documents/chat2note-config.json にエクスポートしました';

  @override
  String exportFailed(String error) {
    return 'エクスポート失敗: $error';
  }

  @override
  String get jsonApplied => 'JSON 設定を適用しました';

  @override
  String parseFailed(String error) {
    return '解析失敗: $error';
  }

  @override
  String get settingsSaved => '設定を保存しました';

  @override
  String connectionSuccess(String message) {
    return '接続成功 · $message...';
  }

  @override
  String connectionFailed(String error) {
    return '接続失敗: $error';
  }

  @override
  String get customConfig => 'カスタム設定';

  @override
  String get clearConfig => '設定をクリア';

  @override
  String boundTo(Object name) {
    return 'バインド済み: $name';
  }

  @override
  String get configCleared => '設定をクリアしました';
}
