part of 'store_form_cubit.dart';

/// - `loading` : ouverture par un lien, le magasin est relu ;
/// - `loadFailed` : cette relecture a échoué (nouvel essai possible) ;
/// - `notFound` : magasin absent (archivé, autre société) ;
/// - `unavailable` : back sans la fonction, l'écran se referme sans erreur.
enum StoreFormStatus {
  loading,
  loadFailed,
  notFound,
  editing,
  submitting,
  saved,
  unavailable,
}

class StoreFormState extends Equatable {
  const StoreFormState({
    required this.status,
    required this.country,
    required this.hours,
    this.storeId,
    this.name = '',
    this.addressText = '',
    this.addressLabel = '',
    this.lat,
    this.lng,
    this.city = '',
    this.phone = '',
    this.showErrors = false,
    this.error,
    this.originalCountry,
    this.originalTimezone,
    this.originalLat,
    this.originalLng,
    this.addressError,
  });

  final StoreFormStatus status;

  /// Magasin modifié ; `null` pour une création.
  final String? storeId;
  final String name;

  /// Texte du champ d'adresse, tel qu'affiché.
  final String addressText;

  /// Adresse complète envoyée au back (`addressLabel`), celle de la
  /// suggestion choisie.
  final String addressLabel;

  /// Position de l'adresse ; nulle tant qu'aucune suggestion n'est choisie,
  /// ou dès que le texte est retouché après le choix.
  final double? lat;
  final double? lng;
  final String city;

  /// Code pays à deux lettres, jamais nul.
  final String country;

  /// Saisie libre ; mise au format international à l'envoi.
  final String phone;
  final StoreHoursDraft hours;

  /// Un envoi a été tenté : les erreurs s'affichent.
  final bool showErrors;

  /// Refus du serveur au dernier envoi, ou échec de la relecture.
  final AppException? error;

  /// Pays, fuseau et position du magasin modifié : le fuseau est gardé tant
  /// que ni le pays ni la position ne changent.
  final String? originalCountry;
  final String? originalTimezone;
  final double? originalLat;
  final double? originalLng;

  /// La suggestion choisie n'a pas pu être placée sur la carte (réseau,
  /// serveur). Effacée à la prochaine saisie ou au prochain choix.
  final AppException? addressError;

  /// Fuseau d'origine encore valable : même pays, même position.
  bool get keepsOriginalTimezone =>
      (originalTimezone?.trim().isNotEmpty ?? false) &&
      originalCountry == country &&
      originalLat == lat &&
      originalLng == lng;

  bool get isEditing => storeId != null;

  bool get nameMissing => name.trim().isEmpty;

  bool get addressMissing => addressText.trim().isEmpty;

  /// Adresse tapée mais jamais choisie dans la liste : pas de position.
  bool get addressNotLocated =>
      !addressMissing && (lat == null || lng == null || addressLabel.isEmpty);

  bool get cityMissing => city.trim().isEmpty;

  /// La ville manque alors que l'adresse est là : sans adresse, seule
  /// l'erreur de l'adresse s'affiche (la ville vient d'elle).
  bool get cityError => cityMissing && !addressMissing;

  /// Téléphone au format E.164, `null` quand il est vide.
  String? get phoneE164 => phone.trim().isEmpty
      ? null
      : internationalizeRecipientPhone(phone, country);

  bool get phoneInvalid {
    final e164 = phoneE164;
    return e164 != null && !kRecipientPhoneE164.hasMatch(e164);
  }

  List<HoursIssue> get hoursIssues => hours.validate();

  /// Champs en cause, dans l'ordre de l'écran (analytics, jamais de valeur).
  List<String> get invalidFields => [
    if (nameMissing) 'name',
    if (addressMissing || addressNotLocated) 'address',
    if (cityError) 'city',
    if (phoneInvalid) 'phone',
    if (hoursIssues.isNotEmpty) 'hours',
  ];

  bool get isValid => invalidFields.isEmpty;

  StoreFormState copyWith({
    StoreFormStatus? status,
    String? name,
    String? addressText,
    String? addressLabel,
    double? lat,
    double? lng,
    bool clearPosition = false,
    String? city,
    String? country,
    String? phone,
    StoreHoursDraft? hours,
    bool? showErrors,
    AppException? error,
    AppException? addressError,
    bool clearAddressError = false,
  }) => StoreFormState(
    status: status ?? this.status,
    storeId: storeId,
    name: name ?? this.name,
    addressText: addressText ?? this.addressText,
    addressLabel: clearPosition ? '' : (addressLabel ?? this.addressLabel),
    lat: clearPosition ? null : (lat ?? this.lat),
    lng: clearPosition ? null : (lng ?? this.lng),
    city: city ?? this.city,
    country: country ?? this.country,
    phone: phone ?? this.phone,
    hours: hours ?? this.hours,
    showErrors: showErrors ?? this.showErrors,
    error: error,
    originalCountry: originalCountry,
    originalTimezone: originalTimezone,
    originalLat: originalLat,
    originalLng: originalLng,
    addressError: clearAddressError
        ? null
        : (addressError ?? this.addressError),
  );

  @override
  List<Object?> get props => [
    status,
    storeId,
    name,
    addressText,
    addressLabel,
    lat,
    lng,
    city,
    country,
    phone,
    hours,
    showErrors,
    error,
    originalCountry,
    originalTimezone,
    originalLat,
    originalLng,
    addressError,
  ];
}
