/// Onglets de « Colis du magasin » (`StoreParcelTab` du back).
enum StoreParcelTab {
  /// Colis attendus : au départ (acceptés) ou à l'arrivée (remis, en route).
  toReceive('TO_RECEIVE', 'to_receive'),

  /// Colis arrivés au magasin, à remettre au destinataire.
  toDeliver('TO_DELIVER', 'to_deliver');

  const StoreParcelTab(this.wire, this.analyticsName);

  /// Valeur du paramètre `tab` du back.
  final String wire;

  /// Valeur des propriétés analytics et du paramètre `tab` de la route.
  final String analyticsName;

  /// Onglet d'une URL (`?tab=to_deliver`) ; « À recevoir » par défaut.
  static StoreParcelTab fromQuery(String? raw) =>
      raw == toDeliver.analyticsName || raw == toDeliver.wire
      ? toDeliver
      : toReceive;
}

/// Un colis de « Colis du magasin » (`StoreParcelResponse`).
///
/// Vie privée : le back n'envoie ni téléphone, ni montant, ni nom complet ;
/// ce modèle ne lit de toute façon que les champs ci-dessous (un champ en
/// trop n'atteint jamais l'écran). Le prénom du destinataire ne s'affiche
/// que côté arrivée ([visibleRecipientName]).
class StoreParcelModel {
  const StoreParcelModel({
    required this.bidId,
    this.trackingNumber = '',
    this.content,
    this.weightKg,
    this.senderShortName,
    this.recipientShortName,
    this.status = '',
    this.departureDate,
    this.routeLabel,
    this.canNotifyRecipient = false,
    this.side,
    this.announcementId,
    this.tripParcelCount,
  });

  factory StoreParcelModel.fromJson(Map<String, dynamic> json) =>
      StoreParcelModel(
        bidId: json['bidId'] as String? ?? '',
        trackingNumber: json['trackingNumber'] as String? ?? '',
        content: _text(json['content']),
        weightKg: (json['weightKg'] as num?)?.toDouble(),
        senderShortName: _text(json['senderShortName']),
        recipientShortName: _text(json['recipientShortName']),
        status: json['status'] as String? ?? '',
        departureDate: DateTime.tryParse(
          json['departureDate'] as String? ?? '',
        ),
        routeLabel: _text(json['routeLabel']),
        canNotifyRecipient: json['canNotifyRecipient'] as bool? ?? false,
        side: _text(json['side']),
        announcementId: _text(json['announcementId']),
        tripParcelCount: (json['tripParcelCount'] as num?)?.toInt(),
      );

  static String? _text(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Statuts d'un colis attendu ou présent au magasin d'arrivée.
  static const arrivalSideStatuses = {'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

  final String bidId;
  final String trackingNumber;

  /// Description (contacts masqués par le back) ou catégories.
  final String? content;
  final double? weightKg;

  /// Prénom et initiale de l'expéditeur.
  final String? senderShortName;

  /// Prénom et initiale du destinataire, côté arrivée seulement.
  final String? recipientShortName;

  /// Statut du colis (`ACCEPTED`, `HANDED_OVER`, `IN_TRANSIT`, `ARRIVED`…).
  final String status;
  final DateTime? departureDate;

  /// « Paris → Abidjan », composé par le back.
  final String? routeLabel;

  /// Le destinataire peut être prévenu par WhatsApp (écran 18, T9).
  final bool canNotifyRecipient;

  /// Côté du magasin pour ce colis (`DEPARTURE` ou `ARRIVAL`). Facultatif :
  /// un ancien back ne l'envoie pas, le côté se déduit alors du statut (sa
  /// liste ne montre un colis remis ou en route que côté arrivée).
  final String? side;

  /// Trajet du colis (`announcementId`) et, côté départ seulement, nombre
  /// de ses colis reçus à remettre au voyageur (`tripParcelCount`, `0` s'il
  /// n'y en a aucun) : ils ouvrent « Remettre les {n} colis » (lot du
  /// trajet). Absents (ancien back) : seul « Remettre ce colis » s'affiche.
  final String? announcementId;
  final int? tripParcelCount;

  /// Colis reçu au magasin de départ, à remettre au voyageur (passage 2) :
  /// la liste « À recevoir » du départ le contient depuis le correctif (a)
  /// du back. Ancien back (sans `side`) : jamais.
  bool get isToHandOver => side == 'DEPARTURE' && status == 'HANDED_OVER';

  /// Ligne du côté arrivée : le colis est attendu ou présent au magasin
  /// d'arrivée.
  bool get isArrivalSide =>
      side != null ? side == 'ARRIVAL' : arrivalSideStatuses.contains(status);

  /// Prénom du destinataire à afficher : jamais côté départ, même si un back
  /// l'envoyait.
  String? get visibleRecipientName => isArrivalSide ? recipientShortName : null;
}

/// Une page de « Colis du magasin » (`PageResponse` du back : seuls
/// `content`, `page`, `last` et `totalElements` servent).
class StoreParcelPage {
  const StoreParcelPage({
    required this.content,
    required this.page,
    required this.last,
    this.totalElements = 0,
  });

  factory StoreParcelPage.fromJson(Map<String, dynamic> json) =>
      StoreParcelPage(
        content: (json['content'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(StoreParcelModel.fromJson)
            .toList(),
        page: (json['page'] as num?)?.toInt() ?? 0,
        last: json['last'] as bool? ?? true,
        totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
      );

  final List<StoreParcelModel> content;
  final int page;
  final bool last;
  final int totalElements;
}
