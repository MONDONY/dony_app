import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';

class ProfilePublicModel {
  const ProfilePublicModel({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.kycVerified,
    required this.isProAccount,
    required this.gpPro,
    required this.completedBidsCount,
    required this.averageRating,
    required this.ratingCount,
    required this.memberSince,
    required this.badges,
    this.contactMode,
    this.responseDelayHours,
    this.bio,
    this.languages = const [],
    this.phoneVerified = false,
    this.phoneYadonyVerified = false,
    this.emailVerified = false,
    this.residenceCountry,
    this.measuredResponseMinutes,
    this.lastSeenDaysAgo,
    this.travelerStatus,
    this.businessName,
    this.businessRegistrationNumber,
    this.businessCountry,
    this.stores = const [],
    this.completedTripsCount,
    this.posterUrl,
    this.posterFocalY = 0.5,
    this.tagline,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final bool kycVerified;
  final bool isProAccount;
  final bool gpPro;
  final int completedBidsCount;
  final double averageRating;
  final int ratingCount;
  final String memberSince;
  final List<String> badges;
  final String? contactMode;
  final int? responseDelayHours;
  final String? bio;
  final List<String> languages;

  /// Vérifications du compte (FLUTTER-4H). Booléens seulement : le serveur
  /// n'envoie jamais le numéro ni l'e-mail.
  final bool phoneVerified;

  /// Numéro déclaré sans SMS et vérifié par l'équipe Yadony. `phoneVerified`
  /// ne couvre que le SMS. Absent sur un ancien back : faux.
  final bool phoneYadonyVerified;
  final bool emailVerified;

  /// Code ISO2 du pays de résidence, présent seulement si l'utilisateur a
  /// choisi de l'afficher (filtré côté serveur).
  final String? residenceCountry;

  /// Temps de réponse mesuré (médiane, minutes) sur 90 jours ; nul sous trois
  /// décisions ou pour un back antérieur (FLUTTER-4H partie 2).
  final int? measuredResponseMinutes;

  /// Jours depuis la dernière ouverture de l'app (0 = aujourd'hui) ; nul si
  /// l'utilisateur la masque ou si elle est inconnue.
  final int? lastSeenDaysAgo;

  /// Statut légal déclaré (lot 2) ; `null` : non déclaré ou back antérieur.
  final TravelerStatus? travelerStatus;

  /// Raison sociale, numéro et pays d'immatriculation d'un professionnel,
  /// déclarés par lui et non vérifiés par Yadony. `null` pour un particulier.
  final String? businessName;
  final String? businessRegistrationNumber;
  final String? businessCountry;

  /// Magasins d'une société : nom, adresse, horaires, ouvert ou fermé. Jamais
  /// de téléphone (le back ne l'envoie pas, et l'app l'écarte si besoin).
  /// Vide pour un particulier, drapeau éteint ou back antérieur.
  final List<StoreModel> stores;

  /// Trajets réalisés comme voyageur, sans les envois ; nul sur un back
  /// antérieur (le chiffre est alors masqué).
  final int? completedTripsCount;

  /// Affiche de couverture d'un GP Pro, validée par l'équipe ; nulle sinon
  /// (ou serveur antérieur) : le bandeau reste gris.
  final String? posterUrl;

  /// Partie de l'affiche montrée dans le bandeau : 0 = haut, 1 = bas.
  final double posterFocalY;

  /// Phrase d'accroche du GP Pro, sous son nom.
  final String? tagline;

  factory ProfilePublicModel.fromJson(Map<String, dynamic> json) {
    return ProfilePublicModel(
      userId: json['userId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      kycVerified: json['kycVerified'] as bool? ?? false,
      isProAccount: json['isProAccount'] as bool? ?? false,
      gpPro: json['gpPro'] as bool? ?? false,
      completedBidsCount: json['completedBidsCount'] as int? ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: json['ratingCount'] as int? ?? 0,
      memberSince: json['memberSince'] as String? ?? '',
      badges:
          (json['badges'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      contactMode: json['contactMode'] as String?,
      responseDelayHours: json['responseDelayHours'] as int?,
      bio: json['bio'] as String?,
      languages:
          (json['languages'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      phoneVerified: json['phoneVerified'] as bool? ?? false,
      phoneYadonyVerified: json['phoneYadonyVerified'] as bool? ?? false,
      emailVerified: json['emailVerified'] as bool? ?? false,
      residenceCountry: json['residenceCountry'] as String?,
      measuredResponseMinutes: (json['measuredResponseMinutes'] as num?)
          ?.toInt(),
      lastSeenDaysAgo: (json['lastSeenDaysAgo'] as num?)?.toInt(),
      travelerStatus: TravelerStatus.parse(json['travelerStatus'] as String?),
      businessName: json['businessName'] as String?,
      businessRegistrationNumber: json['businessRegistrationNumber'] as String?,
      businessCountry: json['businessCountry'] as String?,
      stores: [
        for (final store in storesFromJson(json['stores']))
          store.withoutPhone(),
      ],
      completedTripsCount: (json['completedTripsCount'] as num?)?.toInt(),
      posterUrl: _nonBlank(json['posterUrl'] as String?),
      posterFocalY: ((json['posterFocalY'] as num?)?.toDouble() ?? 0.5).clamp(
        0.0,
        1.0,
      ),
      tagline: _nonBlank(json['tagline'] as String?),
    );
  }

  /// Même profil avec l'affiche et la phrase de « Ma vitrine », pour l'aperçu
  /// du pro (son affiche en attente n'est pas encore sur le profil public).
  ProfilePublicModel withVitrine({
    String? posterUrl,
    double posterFocalY = 0.5,
    String? tagline,
  }) => ProfilePublicModel(
    userId: userId,
    displayName: displayName,
    avatarUrl: avatarUrl,
    kycVerified: kycVerified,
    isProAccount: isProAccount,
    gpPro: gpPro,
    completedBidsCount: completedBidsCount,
    averageRating: averageRating,
    ratingCount: ratingCount,
    memberSince: memberSince,
    badges: badges,
    contactMode: contactMode,
    responseDelayHours: responseDelayHours,
    bio: bio,
    languages: languages,
    phoneVerified: phoneVerified,
    phoneYadonyVerified: phoneYadonyVerified,
    emailVerified: emailVerified,
    residenceCountry: residenceCountry,
    measuredResponseMinutes: measuredResponseMinutes,
    lastSeenDaysAgo: lastSeenDaysAgo,
    travelerStatus: travelerStatus,
    businessName: businessName,
    businessRegistrationNumber: businessRegistrationNumber,
    businessCountry: businessCountry,
    stores: stores,
    completedTripsCount: completedTripsCount,
    posterUrl: posterUrl,
    posterFocalY: posterFocalY,
    tagline: tagline,
  );

  static String? _nonBlank(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
