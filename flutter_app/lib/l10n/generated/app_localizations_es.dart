// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · Cargando';

  @override
  String get tabAll => 'Todo';

  @override
  String get tabSend => 'Enviar';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get search => 'Buscar';

  @override
  String get addNote => 'Añadir nota';

  @override
  String get editNote => 'Editar nota';

  @override
  String get noteName => 'Nombre de la nota';

  @override
  String get avatar => 'Avatar';

  @override
  String get themeColor => 'Color del tema';

  @override
  String get selectSaveFolder => 'Toca para elegir carpeta';

  @override
  String get saveFolderSelected => 'Carpeta seleccionada';

  @override
  String get setAsDefaultNote => 'Usar como nota predeterminada';

  @override
  String get cancel => 'Cancelar';

  @override
  String get add => 'Añadir';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get defaultBadge => 'Predeterminada';

  @override
  String get rebindFolder => 'Volver a vincular carpeta';

  @override
  String get deleteNote => 'Eliminar nota';

  @override
  String confirmDeleteNote(String name) {
    return '¿Eliminar “$name” y todos sus registros de envío?';
  }

  @override
  String get allFilesPermissionTitle =>
      'Se requiere acceso a todos los archivos';

  @override
  String get allFilesPermissionBody =>
      'Las notas se guardarán en Documents/<nombre de nota>/ del dispositivo.';

  @override
  String get grant => 'Conceder';

  @override
  String get refreshGranted => '¿Concedido? Actualizar';

  @override
  String get notes => 'Notas';

  @override
  String get sendRecords => 'Registros de envío';

  @override
  String get noMatchingSendRecords => 'No hay registros coincidentes';

  @override
  String get noMatchingNotes => 'No hay notas coincidentes';

  @override
  String get noNotesYet => 'Aún no hay notas';

  @override
  String get tryAnotherKeyword => 'Prueba otra palabra clave';

  @override
  String get tapAddToStart => 'Toca Añadir abajo a la derecha para empezar';

  @override
  String get searchNotes => 'Buscar notas';

  @override
  String get searchNoteContent => 'Buscar en notas...';

  @override
  String reboundTo(String path) {
    return 'Vinculado a $path';
  }

  @override
  String get selectionCanceled => 'Selección cancelada';

  @override
  String get enterNoteName => 'Introduce un nombre de nota';

  @override
  String get selectFolderFirst => 'Elige primero una carpeta';

  @override
  String get send => 'Enviar';

  @override
  String get addNoteFirst => 'Añade primero una nota en Todo';

  @override
  String get clearChat => 'Borrar chat';

  @override
  String get reboundFolderDone => 'Carpeta vinculada';

  @override
  String get copied => 'Copiado';

  @override
  String resaved(String name) {
    return 'Guardado de nuevo: $name';
  }

  @override
  String get sendAnythingTitle => 'Envía cualquier texto o idea';

  @override
  String get sendAnythingSubtitle =>
      'La IA lo organizará como nota Markdown de Obsidian';

  @override
  String get permissionNeedAllFiles =>
      'Guardar notas requiere acceso a todos los archivos';

  @override
  String get granted => 'Concedido';

  @override
  String get noteNoFolder => 'Esta nota no tiene carpeta vinculada';

  @override
  String get bind => 'Vincular';

  @override
  String get pickImage => 'Elegir imagen';

  @override
  String get pasteImage => 'Pegar imagen';

  @override
  String get holdToRecord => 'Mantén para grabar';

  @override
  String get recordPermissionDenied =>
      'No se concedió permiso para el micrófono';

  @override
  String get recordFailed => 'Error al grabar';

  @override
  String get audioAttachment => 'Adjunto de audio';

  @override
  String get expandEditor => 'Abrir editor';

  @override
  String get collapse => 'Contraer';

  @override
  String get expandEditorHint => '👈 Abrir editor';

  @override
  String get pickFromGallery => 'Desde galería';

  @override
  String get takePhoto => 'Hacer foto';

  @override
  String get pickFromFile => 'Desde archivos';

  @override
  String get clipboardNoImage => 'No hay imagen utilizable en el portapapeles';

  @override
  String editorCount(int count) {
    return 'Editor ($count caracteres)';
  }

  @override
  String get editorHint => 'Escribe tus ideas aquí...';

  @override
  String get longEditorTip => 'Consejo: Enter inserta saltos de línea';

  @override
  String get preview => 'Vista previa';

  @override
  String get deleteConversation => 'Eliminar esta conversación';

  @override
  String get confirmDeleteConversation =>
      '¿Eliminar este mensaje y su pregunta asociada?';

  @override
  String get confirmClearChat =>
      '¿Borrar todos los registros de esta nota? Los archivos no se eliminarán.';

  @override
  String get expand => 'Expandir';

  @override
  String get copy => 'Copiar';

  @override
  String get resave => 'Guardar de nuevo';

  @override
  String get retry => 'Reintentar';

  @override
  String get errorOccurred => 'Ha ocurrido un error';

  @override
  String get waitingForResponse => 'Esperando respuesta';

  @override
  String get settings => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get languageChinese => 'Chino';

  @override
  String get languageEnglish => 'Inglés';

  @override
  String get languageFrench => 'Francés';

  @override
  String get languageRussian => 'Ruso';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageJapanese => 'Japonés';

  @override
  String get apiConfig => 'Configuración del modelo IA';

  @override
  String get modelName => 'Nombre del modelo';

  @override
  String get apiExtraParams => 'Parámetros personalizados de solicitud';

  @override
  String get outputExtension => 'Extensión del archivo';

  @override
  String get saveSettings => 'Guardar ajustes';

  @override
  String get testConnection => 'Probar conexión';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get primaryThemeColor => 'Color principal';

  @override
  String get fontScale => 'Tamaño de texto';

  @override
  String get configJson => 'Archivo de configuración (JSON)';

  @override
  String get collapseEdit => 'Contraer editor';

  @override
  String get expandConfigJson => 'Editar JSON';

  @override
  String get jsonLoadHint => 'Toca Cargar actual...';

  @override
  String get loadCurrent => 'Cargar actual';

  @override
  String get importFile => 'Importar';

  @override
  String get exportFile => 'Exportar';

  @override
  String get apply => 'Aplicar';

  @override
  String get about => 'Acerca de';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => 'Latest release';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => 'Permisos';

  @override
  String get permissionInfoBody =>
      'Se necesita acceso a todos los archivos para escribir en las carpetas elegidas';

  @override
  String get goAuthorize => 'Autorizar';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable =>
      'No se pudo obtener la ruta. Concede primero acceso a todos los archivos.';

  @override
  String get exportedConfig => 'Exportado a Documents/chat2note-config.json';

  @override
  String exportFailed(String error) {
    return 'Error al exportar: $error';
  }

  @override
  String get jsonApplied => 'Configuración JSON aplicada';

  @override
  String parseFailed(String error) {
    return 'Error de análisis: $error';
  }

  @override
  String get settingsSaved => 'Ajustes guardados';

  @override
  String connectionSuccess(String message) {
    return 'Conexión correcta · $message...';
  }

  @override
  String connectionFailed(String error) {
    return 'Error de conexión: $error';
  }

  @override
  String get customConfig => 'Configuración personalizada';

  @override
  String get clearConfig => 'Borrar configuración';

  @override
  String boundTo(Object name) {
    return 'Vinculado: $name';
  }

  @override
  String get configCleared => 'Configuración borrada';
}
