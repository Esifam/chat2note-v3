// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · Загрузка';

  @override
  String get tabAll => 'Все';

  @override
  String get tabSend => 'Отправить';

  @override
  String get tabSettings => 'Настройки';

  @override
  String get search => 'Поиск';

  @override
  String get addNote => 'Добавить заметку';

  @override
  String get editNote => 'Редактировать заметку';

  @override
  String get noteName => 'Название заметки';

  @override
  String get avatar => 'Аватар';

  @override
  String get themeColor => 'Цвет темы';

  @override
  String get selectSaveFolder => 'Нажмите, чтобы выбрать папку';

  @override
  String get saveFolderSelected => 'Папка выбрана';

  @override
  String get setAsDefaultNote => 'Сделать заметкой по умолчанию';

  @override
  String get cancel => 'Отмена';

  @override
  String get add => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get defaultBadge => 'По умолчанию';

  @override
  String get rebindFolder => 'Перепривязать папку';

  @override
  String get deleteNote => 'Удалить заметку';

  @override
  String confirmDeleteNote(String name) {
    return 'Удалить «$name» и все записи отправки?';
  }

  @override
  String get allFilesPermissionTitle => 'Требуется доступ ко всем файлам';

  @override
  String get allFilesPermissionBody =>
      'Заметки будут сохраняться в Documents/<название заметки>/ на устройстве.';

  @override
  String get grant => 'Разрешить';

  @override
  String get refreshGranted => 'Разрешено? Обновить';

  @override
  String get notes => 'Заметки';

  @override
  String get sendRecords => 'Записи отправки';

  @override
  String get noMatchingSendRecords => 'Нет подходящих записей';

  @override
  String get noMatchingNotes => 'Нет подходящих заметок';

  @override
  String get noNotesYet => 'Заметок пока нет';

  @override
  String get tryAnotherKeyword => 'Попробуйте другое слово';

  @override
  String get tapAddToStart => 'Нажмите Добавить внизу справа';

  @override
  String get searchNotes => 'Поиск заметок';

  @override
  String get searchNoteContent => 'Искать в заметках...';

  @override
  String reboundTo(String path) {
    return 'Перепривязано к $path';
  }

  @override
  String get selectionCanceled => 'Выбор отменён';

  @override
  String get enterNoteName => 'Введите название заметки';

  @override
  String get selectFolderFirst => 'Сначала выберите папку';

  @override
  String get send => 'Отправить';

  @override
  String get addNoteFirst => 'Сначала добавьте заметку во Все';

  @override
  String get clearChat => 'Очистить чат';

  @override
  String get reboundFolderDone => 'Папка перепривязана';

  @override
  String get copied => 'Скопировано';

  @override
  String resaved(String name) {
    return 'Сохранено заново: $name';
  }

  @override
  String get sendAnythingTitle => 'Отправьте текст или идею';

  @override
  String get sendAnythingSubtitle =>
      'ИИ оформит это как Markdown-заметку Obsidian';

  @override
  String get permissionNeedAllFiles =>
      'Для сохранения нужен доступ ко всем файлам';

  @override
  String get granted => 'Разрешено';

  @override
  String get noteNoFolder => 'У этой заметки нет папки сохранения';

  @override
  String get bind => 'Привязать';

  @override
  String get pickImage => 'Выбрать изображение';

  @override
  String get pasteImage => 'Вставить изображение';

  @override
  String get holdToRecord => 'Удерживайте для записи';

  @override
  String get recordPermissionDenied => 'Нет разрешения на микрофон';

  @override
  String get recordFailed => 'Не удалось записать звук';

  @override
  String get audioAttachment => 'Аудиовложение';

  @override
  String get expandEditor => 'Открыть редактор';

  @override
  String get collapse => 'Свернуть';

  @override
  String get expandEditorHint => '👈 Открыть редактор';

  @override
  String get pickFromGallery => 'Из галереи';

  @override
  String get takePhoto => 'Сделать фото';

  @override
  String get pickFromFile => 'Из файлов';

  @override
  String get clipboardNoImage => 'В буфере нет подходящего изображения';

  @override
  String editorCount(int count) {
    return 'Редактор ($count зн.)';
  }

  @override
  String get editorHint => 'Напишите свои мысли здесь...';

  @override
  String get longEditorTip => 'Подсказка: Enter добавляет перенос строки';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get deleteConversation => 'Удалить этот диалог';

  @override
  String get confirmDeleteConversation =>
      'Удалить это сообщение и связанный запрос?';

  @override
  String get confirmClearChat =>
      'Очистить все записи этой заметки? Файлы заметок не будут удалены.';

  @override
  String get expand => 'Развернуть';

  @override
  String get copy => 'Копировать';

  @override
  String get resave => 'Сохранить снова';

  @override
  String get retry => 'Повторить';

  @override
  String get errorOccurred => 'Произошла ошибка';

  @override
  String get waitingForResponse => 'Ожидание ответа';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get languageChinese => 'Китайский';

  @override
  String get languageEnglish => 'Английский';

  @override
  String get languageFrench => 'Французский';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageSpanish => 'Испанский';

  @override
  String get languageJapanese => 'Японский';

  @override
  String get apiConfig => 'Настройки модели ИИ';

  @override
  String get modelName => 'Название модели';

  @override
  String get apiExtraParams => 'Пользовательские параметры запроса';

  @override
  String get outputExtension => 'Расширение файла';

  @override
  String get saveSettings => 'Сохранить настройки';

  @override
  String get testConnection => 'Тест связи';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get primaryThemeColor => 'Основной цвет';

  @override
  String get fontScale => 'Размер текста';

  @override
  String get configJson => 'Файл настроек (JSON)';

  @override
  String get collapseEdit => 'Свернуть редактор';

  @override
  String get expandConfigJson => 'Редактировать JSON';

  @override
  String get jsonLoadHint => 'Нажмите Загрузить текущие...';

  @override
  String get loadCurrent => 'Загрузить текущие';

  @override
  String get importFile => 'Импорт';

  @override
  String get exportFile => 'Экспорт';

  @override
  String get apply => 'Применить';

  @override
  String get about => 'О приложении';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => 'Latest release';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => 'Разрешения';

  @override
  String get permissionInfoBody =>
      'Доступ ко всем файлам нужен для записи в выбранные папки';

  @override
  String get goAuthorize => 'Разрешить';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable =>
      'Не удалось получить путь. Сначала разрешите доступ ко всем файлам.';

  @override
  String get exportedConfig =>
      'Экспортировано в Documents/chat2note-config.json';

  @override
  String exportFailed(String error) {
    return 'Ошибка экспорта: $error';
  }

  @override
  String get jsonApplied => 'JSON-настройки применены';

  @override
  String parseFailed(String error) {
    return 'Ошибка разбора: $error';
  }

  @override
  String get settingsSaved => 'Настройки сохранены';

  @override
  String connectionSuccess(String message) {
    return 'Соединение успешно · $message...';
  }

  @override
  String connectionFailed(String error) {
    return 'Ошибка соединения: $error';
  }

  @override
  String get customConfig => 'Пользовательская конфигурация';

  @override
  String get clearConfig => 'Очистить конфигурацию';

  @override
  String boundTo(Object name) {
    return 'Привязано: $name';
  }

  @override
  String get configCleared => 'Конфигурация очищена';
}
