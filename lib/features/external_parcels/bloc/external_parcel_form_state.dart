part of 'external_parcel_form_cubit.dart';

/// Champs du formulaire « Nouveau colis », dans l'ordre où ils s'affichent
/// (le premier en erreur est celui vers lequel l'écran défile).
enum ExternalParcelField {
  photo,
  weight,
  category,
  senderName,
  senderPhone,
  recipientName,
  recipientPhone,
}

/// Raisons d'erreur d'un champ (valeurs de `fieldErrors`). L'écran les traduit
/// selon le champ.
abstract final class ExternalParcelFieldError {
  /// Champ vide.
  static const required = 'required';

  /// Valeur refusée (poids, numéro, nature, ou fichier qui n'est pas une
  /// photo).
  static const invalid = 'invalid';

  /// Photo trop lourde, refusée avant tout envoi.
  static const tooLarge = 'too_large';

  /// Photo choisie mais non envoyée au serveur.
  static const uploadFailed = 'upload_failed';

  /// Photo encore en cours d'envoi au moment d'enregistrer.
  static const uploading = 'uploading';

  /// Poids refusé par le serveur : plus que la place restante du trajet.
  static const exceedsCapacity = 'exceeds_capacity';
}

/// Photo du colis : choisie sur l'appareil, envoyée dès le choix. [key] est la
/// clé rendue par le serveur, jointe à la création.
class ExternalParcelPhoto extends Equatable {
  const ExternalParcelPhoto({
    required this.path,
    this.key,
    this.uploading = false,
  });

  final String path;
  final String? key;
  final bool uploading;

  @override
  List<Object?> get props => [path, key, uploading];
}

class ExternalParcelFormState extends Equatable {
  const ExternalParcelFormState({
    required this.senderCountry,
    required this.recipientCountry,
    this.photo,
    this.weight = '',
    this.category,
    this.senderName = '',
    this.senderLocal = '',
    this.recipientName = '',
    this.recipientLocal = '',
    this.fieldErrors = const {},
    this.errorVersion = 0,
    this.remainingKg,
    this.submitting = false,
    this.created,
    this.error,
  });

  final ExternalParcelPhoto? photo;

  /// Poids tel que saisi (« 12,5 »).
  final String weight;

  /// Nature du colis : libellé du catalogue, tel qu'il part au serveur.
  final String? category;
  final String senderName;
  final PhoneCountry senderCountry;

  /// Numéro de l'expéditeur tel que saisi, sans l'indicatif.
  final String senderLocal;
  final String recipientName;
  final PhoneCountry recipientCountry;
  final String recipientLocal;

  /// Raison de l'erreur de chaque champ concerné ([ExternalParcelFieldError]).
  final Map<ExternalParcelField, String> fieldErrors;

  /// Augmente à chaque refus d'une tentative d'enregistrement : l'écran
  /// défile vers le premier champ en erreur même quand la liste est la même
  /// que la fois d'avant.
  final int errorVersion;

  /// Place restante du trajet (kg), donnée par le serveur quand le poids la
  /// dépasse. Gardée jusqu'à la tentative suivante.
  final double? remainingKg;
  final bool submitting;

  /// Colis enregistré : l'écran se ferme.
  final ExternalParcel? created;

  /// Échec qui ne concerne aucun champ (trajet non éligible, limite du trajet,
  /// fonction éteinte, réseau, serveur), à présenter par le catalogue d'erreurs.
  final Object? error;

  /// Le formulaire contient une saisie (photo, poids, nature, nom ou numéro,
  /// même seul) : quitter l'écran la perdrait. L'indicatif choisi seul ne
  /// compte pas.
  bool get hasInput =>
      photo != null ||
      weight.trim().isNotEmpty ||
      (category?.trim().isNotEmpty ?? false) ||
      senderName.trim().isNotEmpty ||
      senderLocal.trim().isNotEmpty ||
      recipientName.trim().isNotEmpty ||
      recipientLocal.trim().isNotEmpty;

  ExternalParcelFormState copyWith({
    ExternalParcelPhoto? photo,
    bool clearPhoto = false,
    String? weight,
    String? category,
    bool clearCategory = false,
    String? senderName,
    PhoneCountry? senderCountry,
    String? senderLocal,
    String? recipientName,
    PhoneCountry? recipientCountry,
    String? recipientLocal,
    Map<ExternalParcelField, String>? fieldErrors,
    int? errorVersion,
    double? remainingKg,
    bool clearRemainingKg = false,
    bool? submitting,
    ExternalParcel? created,
    Object? error,
    bool clearError = false,
  }) => ExternalParcelFormState(
    photo: clearPhoto ? null : (photo ?? this.photo),
    weight: weight ?? this.weight,
    category: clearCategory ? null : (category ?? this.category),
    senderName: senderName ?? this.senderName,
    senderCountry: senderCountry ?? this.senderCountry,
    senderLocal: senderLocal ?? this.senderLocal,
    recipientName: recipientName ?? this.recipientName,
    recipientCountry: recipientCountry ?? this.recipientCountry,
    recipientLocal: recipientLocal ?? this.recipientLocal,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    errorVersion: errorVersion ?? this.errorVersion,
    remainingKg: clearRemainingKg ? null : (remainingKg ?? this.remainingKg),
    submitting: submitting ?? this.submitting,
    created: created ?? this.created,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [
    photo,
    weight,
    category,
    senderName,
    senderCountry.code,
    senderLocal,
    recipientName,
    recipientCountry.code,
    recipientLocal,
    fieldErrors,
    errorVersion,
    remainingKg,
    submitting,
    created,
    error,
  ];
}
