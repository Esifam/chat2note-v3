// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · Loading';

  @override
  String get tabAll => 'All';

  @override
  String get tabSend => 'Send';

  @override
  String get tabSettings => 'Settings';

  @override
  String get search => 'Search';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get noteName => 'Note name';

  @override
  String get avatar => 'Avatar';

  @override
  String get themeColor => 'Theme color';

  @override
  String get selectSaveFolder => 'Tap to choose a save folder';

  @override
  String get saveFolderSelected => 'Save folder selected';

  @override
  String get setAsDefaultNote => 'Set as default note';

  @override
  String get cancel => 'Cancel';

  @override
  String get add => 'Add';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get defaultBadge => 'Default';

  @override
  String get rebindFolder => 'Rebind folder';

  @override
  String get deleteNote => 'Delete note';

  @override
  String confirmDeleteNote(String name) {
    return 'Delete “$name” and all of its send records?';
  }

  @override
  String get allFilesPermissionTitle => 'All files access is required';

  @override
  String get allFilesPermissionBody =>
      'Notes will be saved to Documents/<note name>/ on this device.';

  @override
  String get grant => 'Grant';

  @override
  String get refreshGranted => 'Granted? Refresh';

  @override
  String get notes => 'Notes';

  @override
  String get sendRecords => 'Send records';

  @override
  String get noMatchingSendRecords => 'No matching send records';

  @override
  String get noMatchingNotes => 'No matching notes';

  @override
  String get noNotesYet => 'No notes yet';

  @override
  String get tryAnotherKeyword => 'Try another keyword';

  @override
  String get tapAddToStart => 'Tap Add in the lower right to start';

  @override
  String get searchNotes => 'Search notes';

  @override
  String get searchNoteContent => 'Search note content...';

  @override
  String reboundTo(String path) {
    return 'Rebound to $path';
  }

  @override
  String get selectionCanceled => 'Selection canceled';

  @override
  String get enterNoteName => 'Enter a note name';

  @override
  String get selectFolderFirst => 'Choose a save folder first';

  @override
  String get send => 'Send';

  @override
  String get addNoteFirst => 'Add a note in All first';

  @override
  String get clearChat => 'Clear chat';

  @override
  String get reboundFolderDone => 'Folder rebound';

  @override
  String get copied => 'Copied';

  @override
  String resaved(String name) {
    return 'Saved again: $name';
  }

  @override
  String get sendAnythingTitle => 'Send any text or idea';

  @override
  String get sendAnythingSubtitle =>
      'AI will organize it into an Obsidian Markdown note';

  @override
  String get permissionNeedAllFiles => 'Saving notes requires All files access';

  @override
  String get granted => 'Granted';

  @override
  String get noteNoFolder => 'This note has no bound save folder';

  @override
  String get bind => 'Bind';

  @override
  String get pickImage => 'Choose image';

  @override
  String get pasteImage => 'Paste image';

  @override
  String get holdToRecord => 'Hold to record';

  @override
  String get recordPermissionDenied => 'Microphone permission was not granted';

  @override
  String get recordFailed => 'Recording failed';

  @override
  String get audioAttachment => 'Audio attachment';

  @override
  String get expandEditor => 'Open editor';

  @override
  String get collapse => 'Collapse';

  @override
  String get expandEditorHint => '👈 Open editor';

  @override
  String get pickFromGallery => 'Choose from gallery';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get pickFromFile => 'Choose from files';

  @override
  String get clipboardNoImage => 'No usable image in clipboard';

  @override
  String editorCount(int count) {
    return 'Editor ($count chars)';
  }

  @override
  String get editorHint => 'Write your thoughts here...';

  @override
  String get longEditorTip => 'Tip: use Enter for line breaks in long text';

  @override
  String get preview => 'Preview';

  @override
  String get deleteConversation => 'Delete this conversation';

  @override
  String get confirmDeleteConversation =>
      'Delete this message and its matching prompt?';

  @override
  String get confirmClearChat =>
      'Clear all send records for this note? Note files will not be deleted.';

  @override
  String get expand => 'Expand';

  @override
  String get copy => 'Copy';

  @override
  String get resave => 'Resave';

  @override
  String get retry => 'Retry';

  @override
  String get errorOccurred => 'An error occurred';

  @override
  String get waitingForResponse => 'Waiting for response';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageChinese => 'Chinese';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'French';

  @override
  String get languageRussian => 'Russian';

  @override
  String get languageSpanish => 'Spanish';

  @override
  String get languageJapanese => 'Japanese';

  @override
  String get apiConfig => 'AI model config';

  @override
  String get modelName => 'Model name';

  @override
  String get apiExtraParams => 'Custom request parameters';

  @override
  String get outputExtension => 'Output file extension';

  @override
  String get saveSettings => 'Save settings';

  @override
  String get testConnection => 'Test';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get primaryThemeColor => 'Primary color';

  @override
  String get fontScale => 'Font scale';

  @override
  String get configJson => 'Config file (JSON)';

  @override
  String get collapseEdit => 'Collapse editor';

  @override
  String get expandConfigJson => 'Edit config JSON';

  @override
  String get jsonLoadHint => 'Tap Load current to load...';

  @override
  String get loadCurrent => 'Load current';

  @override
  String get importFile => 'Import file';

  @override
  String get exportFile => 'Export file';

  @override
  String get apply => 'Apply';

  @override
  String get about => 'About';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => 'Latest release';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => 'Permission info';

  @override
  String get permissionInfoBody =>
      'All files access is needed to write to the selected folders';

  @override
  String get goAuthorize => 'Authorize';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable =>
      'Cannot get storage path. Grant All files access first.';

  @override
  String get exportedConfig => 'Exported to Documents/chat2note-config.json';

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get jsonApplied => 'JSON config applied';

  @override
  String parseFailed(String error) {
    return 'Parse failed: $error';
  }

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String connectionSuccess(String message) {
    return 'Connection succeeded · $message...';
  }

  @override
  String connectionFailed(String error) {
    return 'Connection failed: $error';
  }

  @override
  String get customConfig => 'Custom Config';

  @override
  String get clearConfig => 'Clear Config';

  @override
  String boundTo(Object name) {
    return 'Bound: $name';
  }

  @override
  String get configCleared => 'Config cleared';
}
