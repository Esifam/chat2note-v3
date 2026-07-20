// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Chat2note';

  @override
  String get loading => 'Chat2note · Chargement';

  @override
  String get tabAll => 'Tout';

  @override
  String get tabSend => 'Envoyer';

  @override
  String get tabSettings => 'Réglages';

  @override
  String get search => 'Rechercher';

  @override
  String get addNote => 'Ajouter une note';

  @override
  String get editNote => 'Modifier la note';

  @override
  String get noteName => 'Nom de la note';

  @override
  String get avatar => 'Avatar';

  @override
  String get themeColor => 'Couleur du thème';

  @override
  String get selectSaveFolder => 'Touchez pour choisir le dossier';

  @override
  String get saveFolderSelected => 'Dossier sélectionné';

  @override
  String get setAsDefaultNote => 'Définir comme note par défaut';

  @override
  String get cancel => 'Annuler';

  @override
  String get add => 'Ajouter';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get defaultBadge => 'Défaut';

  @override
  String get rebindFolder => 'Relier le dossier';

  @override
  String get deleteNote => 'Supprimer la note';

  @override
  String confirmDeleteNote(String name) {
    return 'Supprimer « $name » et tous ses envois ?';
  }

  @override
  String get allFilesPermissionTitle =>
      'L’accès à tous les fichiers est requis';

  @override
  String get allFilesPermissionBody =>
      'Les notes seront enregistrées dans Documents/<nom de la note>/ sur cet appareil.';

  @override
  String get grant => 'Autoriser';

  @override
  String get refreshGranted => 'Autorisé ? Actualiser';

  @override
  String get notes => 'Notes';

  @override
  String get sendRecords => 'Envois';

  @override
  String get noMatchingSendRecords => 'Aucun envoi correspondant';

  @override
  String get noMatchingNotes => 'Aucune note correspondante';

  @override
  String get noNotesYet => 'Aucune note pour l’instant';

  @override
  String get tryAnotherKeyword => 'Essayez un autre mot-clé';

  @override
  String get tapAddToStart => 'Touchez Ajouter en bas à droite pour commencer';

  @override
  String get searchNotes => 'Rechercher des notes';

  @override
  String get searchNoteContent => 'Rechercher dans les notes...';

  @override
  String reboundTo(String path) {
    return 'Relié à $path';
  }

  @override
  String get selectionCanceled => 'Sélection annulée';

  @override
  String get enterNoteName => 'Saisissez un nom de note';

  @override
  String get selectFolderFirst => 'Choisissez d’abord un dossier';

  @override
  String get send => 'Envoyer';

  @override
  String get addNoteFirst => 'Ajoutez d’abord une note dans Tout';

  @override
  String get clearChat => 'Effacer la conversation';

  @override
  String get reboundFolderDone => 'Dossier relié';

  @override
  String get copied => 'Copié';

  @override
  String resaved(String name) {
    return 'Réenregistré : $name';
  }

  @override
  String get sendAnythingTitle => 'Envoyez un texte ou une idée';

  @override
  String get sendAnythingSubtitle =>
      'L’IA l’organise en note Markdown Obsidian';

  @override
  String get permissionNeedAllFiles =>
      'L’enregistrement nécessite l’accès à tous les fichiers';

  @override
  String get granted => 'Autorisé';

  @override
  String get noteNoFolder => 'Cette note n’a pas de dossier lié';

  @override
  String get bind => 'Lier';

  @override
  String get pickImage => 'Choisir une image';

  @override
  String get pasteImage => 'Coller une image';

  @override
  String get holdToRecord => 'Maintenir pour enregistrer';

  @override
  String get recordPermissionDenied => 'Autorisation du microphone refusée';

  @override
  String get recordFailed => 'Échec de l’enregistrement';

  @override
  String get audioAttachment => 'Pièce audio jointe';

  @override
  String get expandEditor => 'Ouvrir l’éditeur';

  @override
  String get collapse => 'Réduire';

  @override
  String get expandEditorHint => '👈 Ouvrir l’éditeur';

  @override
  String get pickFromGallery => 'Depuis la galerie';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get pickFromFile => 'Depuis les fichiers';

  @override
  String get clipboardNoImage =>
      'Aucune image utilisable dans le presse-papiers';

  @override
  String editorCount(int count) {
    return 'Éditeur ($count caractères)';
  }

  @override
  String get editorHint => 'Écrivez vos idées ici...';

  @override
  String get longEditorTip => 'Astuce : Entrée ajoute un saut de ligne';

  @override
  String get preview => 'Aperçu';

  @override
  String get deleteConversation => 'Supprimer cette conversation';

  @override
  String get confirmDeleteConversation =>
      'Supprimer ce message et la demande associée ?';

  @override
  String get confirmClearChat =>
      'Effacer tous les envois de cette note ? Les fichiers ne seront pas supprimés.';

  @override
  String get expand => 'Déplier';

  @override
  String get copy => 'Copier';

  @override
  String get resave => 'Réenregistrer';

  @override
  String get retry => 'Réessayer';

  @override
  String get errorOccurred => 'Une erreur est survenue';

  @override
  String get waitingForResponse => 'En attente de la réponse';

  @override
  String get settings => 'Réglages';

  @override
  String get language => 'Langue';

  @override
  String get languageSystem => 'Système';

  @override
  String get languageChinese => 'Chinois';

  @override
  String get languageEnglish => 'Anglais';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageRussian => 'Russe';

  @override
  String get languageSpanish => 'Espagnol';

  @override
  String get languageJapanese => 'Japonais';

  @override
  String get apiConfig => 'Configuration du modèle IA';

  @override
  String get modelName => 'Nom du modèle';

  @override
  String get apiExtraParams => 'Paramètres de requête personnalisés';

  @override
  String get outputExtension => 'Extension du fichier';

  @override
  String get saveSettings => 'Enregistrer';

  @override
  String get testConnection => 'Tester la co';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get primaryThemeColor => 'Couleur principale';

  @override
  String get fontScale => 'Taille du texte';

  @override
  String get configJson => 'Fichier de configuration (JSON)';

  @override
  String get collapseEdit => 'Réduire l’édition';

  @override
  String get expandConfigJson => 'Modifier le JSON';

  @override
  String get jsonLoadHint => 'Touchez Charger l’actuel...';

  @override
  String get loadCurrent => 'Charger l’actuel';

  @override
  String get importFile => 'Importer';

  @override
  String get exportFile => 'Exporter';

  @override
  String get apply => 'Appliquer';

  @override
  String get about => 'À propos';

  @override
  String get flutterVersion => 'Chat2note · by · Flutter 3.44';

  @override
  String get downloadSite => 'Latest release';

  @override
  String get downloadSiteBody =>
      'https://github.com/Esifam/chat2note-v3/releases';

  @override
  String get permissionInfo => 'Autorisations';

  @override
  String get permissionInfoBody =>
      'L’accès à tous les fichiers est nécessaire pour écrire dans les dossiers choisis';

  @override
  String get goAuthorize => 'Autoriser';

  @override
  String get saySomething => 'Open ALL the boxes';

  @override
  String get storagePathUnavailable =>
      'Impossible d’obtenir le chemin. Autorisez d’abord l’accès à tous les fichiers.';

  @override
  String get exportedConfig => 'Exporté vers Documents/chat2note-config.json';

  @override
  String exportFailed(String error) {
    return 'Échec de l’export : $error';
  }

  @override
  String get jsonApplied => 'Configuration JSON appliquée';

  @override
  String parseFailed(String error) {
    return 'Échec de l’analyse : $error';
  }

  @override
  String get settingsSaved => 'Réglages enregistrés';

  @override
  String connectionSuccess(String message) {
    return 'Connexion réussie · $message...';
  }

  @override
  String connectionFailed(String error) {
    return 'Connexion échouée : $error';
  }

  @override
  String get customConfig => 'Configuration personnalisée';

  @override
  String get clearConfig => 'Effacer la configuration';

  @override
  String boundTo(Object name) {
    return 'Lié : $name';
  }

  @override
  String get configCleared => 'Configuration effacée';
}
