import 'package:dony/core/utils/server_date_time.dart';
import 'package:equatable/equatable.dart';

/// Ce qui attend l'utilisateur, tel que le back le liste
/// (`GET /me/pending-confirmations`, yadony-back #809). Un `kind` ouvre un seul
/// écran de la fenêtre des confirmations.
enum PendingConfirmationKind {
  /// Écran 1 : l'expéditeur dit s'il a remis son colis.
  askSenderHandover('ASK_SENDER_HANDOVER'),

  /// Écrans 2, 2a, 3 et 3b : le voyageur confirme ou dément une remise.
  confirmHandover('CONFIRM_HANDOVER'),

  /// Écran 5 : l'expéditeur apprend que le voyageur dit « pas reçu ».
  handoverDeniedNotice('HANDOVER_DENIED_NOTICE'),

  /// Écran 6 : le voyageur dit s'il a livré.
  askTravelerDelivery('ASK_TRAVELER_DELIVERY'),

  /// Écran 7 : l'expéditeur confirme ou dément la livraison.
  confirmDelivery('CONFIRM_DELIVERY'),

  /// Écran 8 : le voyageur conteste ou retire sa livraison démentie.
  deliveryDenied('DELIVERY_DENIED'),

  /// Écran HY8 : le voyageur dit s'il a livré un colis hors Yadony arrivé
  /// (ni déclaration ni offre : la ligne porte `externalParcelId`).
  askExternalDelivery('ASK_EXTERNAL_DELIVERY');

  const PendingConfirmationKind(this.wire);

  /// Valeur du fil.
  final String wire;

  static PendingConfirmationKind? fromWire(String? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }

  /// Question (« Avez-vous remis ? », « Avez-vous livré ? ») : seule une
  /// question peut être reportée par « Pas encore ».
  bool get isQuestion =>
      this == askSenderHandover ||
      this == askTravelerDelivery ||
      this == askExternalDelivery;

  /// Nom pour l'analytics (`ask_sender_handover`…).
  String get analytics => wire.toLowerCase();
}

/// Ce que la livraison change à l'argent du colis, d'après son mode de
/// paiement (`paymentMethod`, yadony-back #811). Choisit le texte des écrans
/// 7 et 8.
enum PendingPayment {
  /// Carte (`STRIPE`) ou mobile money (`MOBILE_MONEY`) : Yadony garde le
  /// paiement et le verse au voyageur une fois la livraison validée.
  heldByYadony,

  /// Espèces (`CASH`) : payé en main propre, Yadony ne bloque ni ne verse
  /// rien.
  cash,

  /// Mode absent (back antérieur à #811), ancien (`WAVE`, `ORANGE_MONEY`,
  /// plus jamais traités) ou inconnu : texte neutre, vrai dans tous les cas.
  unknown;

  static PendingPayment fromWire(String? method) => switch (method) {
    'STRIPE' || 'MOBILE_MONEY' => heldByYadony,
    'CASH' => cash,
    _ => unknown,
  };
}

/// Une ligne de la liste « à confirmer ». Dates en UTC. Tout champ peut
/// manquer face à un back ancien : un champ d'écran absent masque sa ligne.
class PendingConfirmation extends Equatable {
  const PendingConfirmation({
    required this.kind,
    this.declarationId,
    this.bidId,
    this.externalParcelId,
    this.announcementId = '',
    this.tripLabel = '',
    this.counterpartName = '',
    String counterpartInitials = '',
    this.parcelSummary = '',
    this.trackingNumber,
    this.declaredAt,
    this.autoConfirmAt,
    this.declarationPhotoUrl,
    this.snoozedUntil,
    this.handoverDeadline,
    this.weightKg,
    this.contentCategory,
    this.counterpartAvatarUrl,
    this.arrivalCity,
    this.arrivalDate,
    this.recipientName,
    this.deliveryPlace,
    this.paymentMethod,
  }) : assert(
         kind == PendingConfirmationKind.askExternalDelivery
             ? externalParcelId != null
             : declarationId != null && bidId != null,
         'ASK_EXTERNAL_DELIVERY needs externalParcelId; any other kind needs '
         'declarationId and bidId.',
       ),
       _counterpartInitials = counterpartInitials;

  /// Déclaration visée, `null` pour un colis hors Yadony.
  final String? declarationId;
  final PendingConfirmationKind kind;

  /// Offre visée, `null` pour un colis hors Yadony.
  final String? bidId;

  /// `ASK_EXTERNAL_DELIVERY` : colis hors Yadony visé (aucun autre `kind` n'en
  /// porte).
  final String? externalParcelId;
  final String announcementId;
  final String tripLabel;
  final String counterpartName;
  final String _counterpartInitials;
  final String parcelSummary;
  final String? trackingNumber;
  final DateTime? declaredAt;
  final DateTime? autoConfirmAt;

  /// URL présignée de courte durée (15 min) : peut ne plus répondre.
  final String? declarationPhotoUrl;

  /// Question reportée par « Pas encore » : la fenêtre ne la rouvre pas avant
  /// cette heure. La ligne reste listée.
  final DateTime? snoozedUntil;

  /// `ASK_SENDER_HANDOVER` : date limite de dépôt.
  final DateTime? handoverDeadline;

  /// `CONFIRM_HANDOVER` : poids du colis.
  final double? weightKg;

  /// `CONFIRM_HANDOVER` : contenu déclaré.
  final String? contentCategory;

  /// `CONFIRM_HANDOVER` : photo de profil de l'expéditeur.
  final String? counterpartAvatarUrl;

  /// `ASK_TRAVELER_DELIVERY` : ville d'arrivée du trajet.
  final String? arrivalCity;

  /// `ASK_TRAVELER_DELIVERY` : jour d'arrivée, jour calendaire sans heure ni
  /// fuseau (`DateTime` local à minuit).
  final DateTime? arrivalDate;

  /// Livraison : destinataire en « Prénom N. ».
  final String? recipientName;

  /// `ASK_TRAVELER_DELIVERY`, `CONFIRM_DELIVERY` : point de livraison.
  final String? deliveryPlace;

  /// Tous les `kind` : mode de paiement du colis tel que le back l'écrit
  /// (`STRIPE`, `CASH`, `MOBILE_MONEY`…), `null` face à un back antérieur à
  /// yadony-back #811.
  final String? paymentMethod;

  /// Identifiant de la ligne pour l'écran : la déclaration, ou le colis hors
  /// Yadony quand la ligne n'en a pas.
  String get rowKey => declarationId ?? externalParcelId ?? '';

  /// Effet de la livraison sur l'argent du colis (textes des écrans 7 et 8).
  PendingPayment get payment => PendingPayment.fromWire(paymentMethod);

  /// Initiales de la contrepartie : celles du back, sinon calculées.
  String get counterpartInitials => _counterpartInitials.isNotEmpty
      ? _counterpartInitials
      : initialsOf(counterpartName);

  /// Initiales du destinataire (« Awa S. » → « AS »), `''` sans destinataire.
  String get recipientInitials => initialsOf(recipientName);

  /// `null` quand le `kind` est inconnu (back plus récent que l'app) ou qu'un
  /// identifiant manque : la ligne est alors ignorée. Un colis hors Yadony
  /// n'a que son `externalParcelId` ; tout autre `kind` veut `declarationId`
  /// et `bidId`.
  static PendingConfirmation? fromJson(Map<String, dynamic> json) {
    final kind = PendingConfirmationKind.fromWire(json['kind'] as String?);
    if (kind == null) return null;
    final declarationId = _text(json['declarationId']);
    final bidId = _text(json['bidId']);
    final externalParcelId = _text(json['externalParcelId']);
    if (kind == PendingConfirmationKind.askExternalDelivery) {
      if (externalParcelId == null) return null;
    } else if (declarationId == null || bidId == null) {
      return null;
    }
    final external = kind == PendingConfirmationKind.askExternalDelivery;
    return PendingConfirmation(
      kind: kind,
      declarationId: external ? null : declarationId,
      bidId: external ? null : bidId,
      externalParcelId: external ? externalParcelId : null,
      announcementId: _text(json['announcementId']) ?? '',
      tripLabel: _text(json['tripLabel']) ?? '',
      counterpartName: _text(json['counterpartName']) ?? '',
      counterpartInitials: _text(json['counterpartInitials']) ?? '',
      parcelSummary: _text(json['parcelSummary']) ?? '',
      trackingNumber: _text(json['trackingNumber']),
      declaredAt: _instant(json['declaredAt']),
      autoConfirmAt: _instant(json['autoConfirmAt']),
      declarationPhotoUrl: _text(json['declarationPhotoUrl']),
      snoozedUntil: _instant(json['snoozedUntil']),
      handoverDeadline: _instant(json['handoverDeadline']),
      weightKg: _number(json['weightKg']),
      contentCategory: _text(json['contentCategory']),
      counterpartAvatarUrl: _text(json['counterpartAvatarUrl']),
      arrivalCity: _text(json['arrivalCity']),
      arrivalDate: _day(json['arrivalDate']),
      recipientName: _text(json['recipientName']),
      deliveryPlace: _text(json['deliveryPlace']),
      paymentMethod: _text(json['paymentMethod'])?.toUpperCase(),
    );
  }

  @override
  List<Object?> get props => [
    declarationId,
    kind,
    bidId,
    externalParcelId,
    announcementId,
    tripLabel,
    counterpartName,
    _counterpartInitials,
    parcelSummary,
    trackingNumber,
    declaredAt,
    autoConfirmAt,
    declarationPhotoUrl,
    snoozedUntil,
    handoverDeadline,
    weightKg,
    contentCategory,
    counterpartAvatarUrl,
    arrivalCity,
    arrivalDate,
    recipientName,
    deliveryPlace,
    paymentMethod,
  ];
}

/// Initiales d'un nom (« Moussa D. » → « MD », « Awa » → « A »), `''` sans
/// nom.
String initialsOf(String? name) {
  final parts = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  return parts
      .take(2)
      .map((p) => String.fromCharCode(p.runes.first))
      .join()
      .toUpperCase();
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _instant(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  try {
    return parseServerDateTime(text).toUtc();
  } on FormatException {
    return null;
  }
}

/// `YYYY-MM-DD` lu comme un jour du calendrier, à minuit local : aucun fuseau
/// ne peut le décaler d'un jour.
DateTime? _day(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (match == null) return null;
  return DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

double? _number(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
