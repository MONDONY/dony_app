// Modèles du fil de négociation du prix d'un trajet.
//
// Parsing manuel, comme `AnnouncementGridItemModel` : ces classes ne sont
// jamais sérialisées vers le serveur (les corps de requête sont construits
// dans le datasource), un aller-retour build_runner n'apporterait rien.

import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

/// Type d'un message du fil.
///
/// Le repli sur [proposal] couvre un futur type inconnu envoyé par un backend
/// plus récent : un fil doit rester lisible plutôt que de lever.
enum BidNegotiationMessageKind { proposal, counter, accept, reject }

BidNegotiationMessageKind bidNegotiationMessageKindFromWire(String? wire) {
  switch (wire) {
    case 'COUNTER':
      return BidNegotiationMessageKind.counter;
    case 'ACCEPT':
      return BidNegotiationMessageKind.accept;
    case 'REJECT':
      return BidNegotiationMessageKind.reject;
    default:
      return BidNegotiationMessageKind.proposal;
  }
}

double? _asDouble(Object? value) => (value as num?)?.toDouble();

DateTime? _asDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

/// Instant du serveur, en UTC même quand il part sans fuseau.
DateTime? _asUtc(Object? value) {
  final date = _asDate(value);
  if (date == null || date.isUtc) return date;
  return DateTime.utc(
    date.year,
    date.month,
    date.day,
    date.hour,
    date.minute,
    date.second,
  );
}

/// Article hors grille : décrit ET chiffré par l'expéditeur. C'est ce que le
/// voyageur n'a jamais tarifé, donc ce qui justifie la négociation.
class BidCustomItem {
  final String id;
  final String label;
  final int quantity;
  final double amountEur;

  const BidCustomItem({
    required this.id,
    required this.label,
    required this.quantity,
    required this.amountEur,
  });

  factory BidCustomItem.fromJson(Map<String, dynamic> json) => BidCustomItem(
    id: json['id'] as String,
    label: json['label'] as String,
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    amountEur: _asDouble(json['amountEur']) ?? 0,
  );

  double get totalEur => amountEur * quantity;
}

/// Ligne de grille telle qu'affichée dans le fil.
///
/// Fil sans grille de commission : prix EXPÉDITEUR (commission au taux figé
/// incluse). Fil à grille (`commissionGridId`) : prix du VOYAGEUR, les frais
/// de service ne se répartissant pas par article (tranches, minimum) ; ils ne
/// comptent que sur le total frais compris, `suggestedGrossEur`.
class BidGridLine {
  final String id;
  final String label;
  final double unitPriceDisplayEur;
  final int quantity;

  const BidGridLine({
    required this.id,
    required this.label,
    required this.unitPriceDisplayEur,
    required this.quantity,
  });

  factory BidGridLine.fromJson(Map<String, dynamic> json) => BidGridLine(
    id: json['id'] as String,
    label: json['label'] as String,
    unitPriceDisplayEur: _asDouble(json['unitPriceDisplayEur']) ?? 0,
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  );

  double get totalEur => unitPriceDisplayEur * quantity;
}

/// Un message du fil : une proposition, une contre-offre, une acceptation ou
/// un refus.
class BidNegotiationMessage {
  final String id;
  final BidNegotiationMessageKind kind;
  final String authorId;

  /// Montant porté par le message. Nul sur un ACCEPT / REJECT.
  final double? proposedGrossEur;

  /// Net du voyageur pour ce message (FLUTTER-NS, yadony-back #516). Servi au
  /// seul voyageur : nul pour l'expéditeur, sur un ACCEPT / REJECT, ou avec un
  /// serveur antérieur. Le fil retombe alors sur [proposedGrossEur].
  final double? proposedNetEur;
  final String? body;
  final DateTime? createdAt;

  const BidNegotiationMessage({
    required this.id,
    required this.kind,
    required this.authorId,
    this.proposedGrossEur,
    this.proposedNetEur,
    this.body,
    this.createdAt,
  });

  factory BidNegotiationMessage.fromJson(Map<String, dynamic> json) =>
      BidNegotiationMessage(
        id: json['id'] as String,
        kind: bidNegotiationMessageKindFromWire(json['kind'] as String?),
        authorId: json['authorId'] as String,
        proposedGrossEur: _asDouble(json['proposedGrossEur']),
        proposedNetEur: _asDouble(json['proposedNetEur']),
        body: json['body'] as String?,
        createdAt: _asDate(json['createdAt']),
      );
}

/// Fil complet d'une négociation de prix.
///
/// [netEur] et [commissionEur] ne sont renseignés que selon le rôle : le
/// backend décide de la vue, le client ne recalcule rien.
class BidNegotiation {
  final String bidId;
  final String announcementId;
  final String status;

  /// `TRAVELER` ou `SENDER`, décidé par le serveur. Mêmes valeurs que le
  /// `role` de [BidNegotiationSummary], pour ne pas avoir deux conventions.
  final String role;
  final int round;
  final int maxRounds;
  final bool myTurn;
  final bool canCounter;
  final String currency;
  final double proposedGrossEur;
  final double? netEur;
  final double? commissionEur;
  final double? suggestedGrossEur;
  final double? weightKg;
  final String? description;
  final String? contentCategory;
  final List<BidGridLine> gridItems;
  final List<BidCustomItem> customItems;
  final List<String> photoUrls;
  final String? counterpartyName;

  /// Identifiant de l'autre partie, pour ouvrir son profil public depuis le
  /// fil (FLUTTER-G8, yadony-back #455). Nul avec un serveur antérieur : la
  /// carte du fil n'est alors pas cliquable.
  final String? counterpartyId;
  final String? departureCity;
  final String? arrivalCity;

  /// Date seule (`yyyy-MM-dd`), pas un instant.
  final DateTime? departureDate;
  final DateTime? expiresAt;
  final List<BidNegotiationMessage> messages;

  /// Mode figé à la proposition. Nul avec un serveur antérieur à yadony-back
  /// #331, qui ne connaissait que la carte et les espèces (distinguées par le
  /// statut seul).
  final BidPaymentMethod? paymentMethod;

  /// Fil rangé dans les archives de l'appelant (yadony-back #423). Le détail
  /// ne le porte pas toujours : `false` par défaut.
  final bool archived;

  /// Accord en espèces en attente du voyageur : heure (UTC) à laquelle le
  /// serveur l'annulera si la commission n'est pas réglée (yadony-back,
  /// FLUTTER-H7). Nulle avec un serveur antérieur ou dans tout autre état :
  /// le fil n'affiche alors pas de compte à rebours.
  final DateTime? commissionDueBy;

  /// Taux de commission figé du fil (ex. `0.12`), servi au seul voyageur
  /// (FLUTTER-NS, yadony-back #516). Présent (ou [commissionGridId] présent),
  /// le voyageur saisit sa contre-offre en NET ; absent (expéditeur, serveur
  /// antérieur), la saisie reste en brut comme avant.
  final double? commissionRate;

  /// L'autre partie détient le badge GP Pro (yadony-back #560).
  final bool counterpartyGpPro;

  /// Grille de commission figée du bid à son ouverture (commission par
  /// paliers). Nulle pour un fil d'avant les grilles ou avec un serveur
  /// antérieur : le fil garde alors son taux figé ([commissionRate]).
  final String? commissionGridId;

  /// Taux spécial figé du bid, servi au seul voyageur (nul sinon). Les frais
  /// de grille sont plafonnés à `net × taux spécial`.
  final double? commissionOverrideRate;

  /// Bon de parrainage figé du bid (ex. `0.5`), servi au seul voyageur (nul
  /// sinon). Il multiplie les frais APRÈS le minimum de la devise.
  final double? commissionVoucherFactor;

  /// Nature du colis : `STANDARD` ou `SHOPPING` (achat en ligne). `STANDARD`
  /// sur un serveur antérieur.
  final String parcelKind;

  /// Achat en ligne : marchand, date de livraison attendue (date seule),
  /// panier et sa capture, valeur du colis et son consentement. Nuls ou
  /// `false` pour un fil ordinaire ou avec un serveur antérieur.
  final String? shoppingMerchantName;
  final DateTime? shoppingExpectedDeliveryDate;
  final String? shoppingCartUrl;
  final String? shoppingCartCaptureUrl;

  /// Articles de la sélection de l'expéditeur, dans l'ordre (vide avec un
  /// serveur antérieur, clé `shoppingItems` absente).
  final List<ShoppingItem> shoppingItems;
  final double? shoppingParcelValue;
  final String? shoppingParcelValueCurrency;
  final bool shoppingConsentGiven;

  /// Les tours sont-ils limités (lot 3) ? Faux pour un fil d'achat en ligne
  /// (tours illimités, la jauge [round]/[maxRounds] ne s'affiche pas) ; vrai
  /// sinon, et absent d'un serveur antérieur : la jauge habituelle reste.
  final bool roundsLimited;

  /// Qui achète chez le marchand (lot 3) : `SENDER` (mode 1) ou `TRAVELER`
  /// (mode 2, préparé). Absent (fil ordinaire, serveur antérieur) : `SENDER`.
  final String shoppingPurchaser;

  /// Achat en ligne, client seul : heure (UTC) à laquelle il sera invité à
  /// choisir un autre voyageur, tant que celui-ci n'a pas répondu. Nulle dès
  /// sa première réponse, pour le voyageur, et avec un serveur antérieur.
  final DateTime? shoppingReplyDueAt;

  /// Achat en ligne : dernier jour pour commander chez le marchand (date
  /// seule). Nul avec un serveur antérieur.
  final DateTime? shoppingOrderBefore;

  const BidNegotiation({
    required this.bidId,
    required this.announcementId,
    required this.status,
    this.role = 'SENDER',
    this.round = 0,
    this.maxRounds = 0,
    this.myTurn = false,
    this.canCounter = false,
    this.currency = 'EUR',
    this.proposedGrossEur = 0,
    this.netEur,
    this.commissionEur,
    this.suggestedGrossEur,
    this.weightKg,
    this.description,
    this.contentCategory,
    this.gridItems = const [],
    this.customItems = const [],
    this.photoUrls = const [],
    this.counterpartyName,
    this.counterpartyId,
    this.departureCity,
    this.arrivalCity,
    this.departureDate,
    this.expiresAt,
    this.messages = const [],
    this.paymentMethod,
    this.archived = false,
    this.commissionDueBy,
    this.commissionRate,
    this.counterpartyGpPro = false,
    this.commissionGridId,
    this.commissionOverrideRate,
    this.commissionVoucherFactor,
    this.parcelKind = 'STANDARD',
    this.shoppingMerchantName,
    this.shoppingExpectedDeliveryDate,
    this.shoppingCartUrl,
    this.shoppingCartCaptureUrl,
    this.shoppingItems = const [],
    this.shoppingParcelValue,
    this.shoppingParcelValueCurrency,
    this.shoppingConsentGiven = false,
    this.roundsLimited = true,
    this.shoppingPurchaser = 'SENDER',
    this.shoppingReplyDueAt,
    this.shoppingOrderBefore,
  });

  factory BidNegotiation.fromJson(Map<String, dynamic> json) => BidNegotiation(
    bidId: json['bidId'] as String,
    announcementId: json['announcementId'] as String,
    status: json['status'] as String,
    role: json['role'] as String? ?? 'SENDER',
    round: (json['round'] as num?)?.toInt() ?? 0,
    maxRounds: (json['maxRounds'] as num?)?.toInt() ?? 0,
    myTurn: json['myTurn'] as bool? ?? false,
    canCounter: json['canCounter'] as bool? ?? false,
    currency: json['currency'] as String? ?? 'EUR',
    proposedGrossEur: _asDouble(json['proposedGrossEur']) ?? 0,
    netEur: _asDouble(json['netEur']),
    commissionEur: _asDouble(json['commissionEur']),
    suggestedGrossEur: _asDouble(json['suggestedGrossEur']),
    weightKg: _asDouble(json['weightKg']),
    description: json['description'] as String?,
    contentCategory: json['contentCategory'] as String?,
    gridItems: ((json['gridItems'] as List<dynamic>?) ?? const [])
        .map((e) => BidGridLine.fromJson(e as Map<String, dynamic>))
        .toList(),
    customItems: ((json['customItems'] as List<dynamic>?) ?? const [])
        .map((e) => BidCustomItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    photoUrls: ((json['photoUrls'] as List<dynamic>?) ?? const [])
        .map((e) => e as String)
        .toList(),
    counterpartyName: json['counterpartyName'] as String?,
    counterpartyId: json['counterpartyId'] as String?,
    departureCity: json['departureCity'] as String?,
    arrivalCity: json['arrivalCity'] as String?,
    departureDate: _asDate(json['departureDate']),
    expiresAt: _asDate(json['expiresAt']),
    messages: ((json['messages'] as List<dynamic>?) ?? const [])
        .map((e) => BidNegotiationMessage.fromJson(e as Map<String, dynamic>))
        .toList(),
    paymentMethod: BidPaymentMethodApi.fromApi(
      json['paymentMethod'] as String?,
    ),
    archived: json['archived'] as bool? ?? false,
    commissionDueBy: _asDate(json['commissionDueBy']),
    commissionRate: _asDouble(json['commissionRate']),
    counterpartyGpPro: json['counterpartyGpPro'] as bool? ?? false,
    commissionGridId: json['commissionGridId'] as String?,
    commissionOverrideRate: _asDouble(json['commissionOverrideRate']),
    commissionVoucherFactor: _asDouble(json['commissionVoucherFactor']),
    parcelKind: json['parcelKind'] as String? ?? 'STANDARD',
    shoppingMerchantName: json['shoppingMerchantName'] as String?,
    shoppingExpectedDeliveryDate: _asDate(json['shoppingExpectedDeliveryDate']),
    shoppingCartUrl: json['shoppingCartUrl'] as String?,
    shoppingCartCaptureUrl: json['shoppingCartCaptureUrl'] as String?,
    shoppingItems: ShoppingItem.listFromJson(json['shoppingItems']),
    shoppingParcelValue: _asDouble(json['shoppingParcelValue']),
    shoppingParcelValueCurrency: json['shoppingParcelValueCurrency'] as String?,
    shoppingConsentGiven: json['shoppingConsentGiven'] as bool? ?? false,
    roundsLimited: json['roundsLimited'] as bool? ?? true,
    shoppingPurchaser: _purchaser(json['shoppingPurchaser']),
    shoppingReplyDueAt: _asUtc(json['shoppingReplyDueAt']),
    shoppingOrderBefore: _asDate(json['shoppingOrderBefore']),
  );

  static String _purchaser(Object? raw) {
    final text = raw is String ? raw.trim().toUpperCase() : '';
    return text.isEmpty ? 'SENDER' : text;
  }

  /// Colis achat en ligne (`parcelKind == 'SHOPPING'`).
  bool get isShopping => parcelKind == 'SHOPPING';

  /// Transport d'un achat en ligne payé en espèces à la livraison, par la
  /// personne qui reçoit le colis. Faux pour un fil ordinaire en espèces (payé
  /// à la remise) et avec un serveur qui ne dit pas le moyen de paiement.
  bool get isCashOnDelivery =>
      isShopping && paymentMethod == BidPaymentMethod.cash;

  /// Le voyageur contre-propose en net : il connaît la grille figée du fil
  /// ou, pour un fil d'avant les grilles, son taux figé.
  bool get counterInNet =>
      isTravelerView && (commissionGridId != null || commissionRate != null);

  /// L'expéditeur lit des lignes de grille au prix du voyageur : sous grille
  /// de commission, le serveur sert `unitPriceDisplay` au net et les frais de
  /// service s'ajoutent au total, alors que sans grille ce prix les inclut.
  bool get senderSeesNetGridLines =>
      !isTravelerView && commissionGridId != null;

  /// Le fil ne se négocie plus (accepté, refusé, annulé, expiré).
  bool get isClosed => status != 'NEGOTIATING';

  /// Statuts d'un accord conclu, jusqu'à la livraison. Le serveur renvoie le
  /// statut brut du colis : une fois payé (`PAYMENT_ESCROWED`), remis ou en
  /// route, le fil s'affichait « Terminé » comme une négociation ratée
  /// (FLUTTER-MM).
  static const dealStatuses = {
    'ACCEPTED',
    'PAYMENT_ESCROWED',
    'HANDED_OVER',
    'IN_TRANSIT',
    'ARRIVED',
    'DELIVERED',
    'COMPLETED',
  };

  /// Le prix est acquis et le colis existe : la suite se passe sur le colis.
  bool get isDealConcluded => dealStatuses.contains(status);

  /// Plus rien n'est attendu de personne : le fil peut être archivé ou
  /// supprimé de sa liste. Même règle que le serveur (yadony-back #423) et que
  /// [BidNegotiationSummary.isClosed] — un accord encore à payer ou à régler
  /// n'est pas terminé.
  bool get isFinished => !kBidNegotiationOpenStatuses.contains(status);

  /// Le serveur dit le rôle, le client ne le devine plus.
  ///
  /// L'ancien discriminant, `netEur != null`, confondait deux causes : le net
  /// est tu à l'expéditeur, mais AUSSI tant qu'aucun brut n'a été proposé. Un
  /// voyageur ouvrant un fil sans montant se voyait donc servir la vue d'en
  /// face. Le repli sur `sender` ne vaut que pour un serveur plus ancien.
  bool get isTravelerView => role == 'TRAVELER';

  /// Rôle du point de vue courant, pour les properties analytics.
  String get viewerRole => isTravelerView ? 'traveler' : 'sender';

  /// Accord scellé côté CARTE : l'expéditeur doit encore payer, le bid part en
  /// soft delete au bout de 24 h si personne ne le fait.
  bool get isAwaitingCardPayment =>
      status == 'AWAITING_PAYMENT' && !_isMobileMoney;

  /// Accord scellé en MOBILE MONEY : la place est déjà réservée, l'expéditeur
  /// confirme le dépôt pawaPay sur son téléphone avant l'échéance, sans quoi
  /// le serveur annule l'accord et rend les kilos.
  bool get isAwaitingMobileMoneyPayment =>
      status == 'AWAITING_PAYMENT' && _isMobileMoney;

  bool get _isMobileMoney => paymentMethod == BidPaymentMethod.mobileMoney;

  /// Accord scellé en ESPÈCES : le bid repart dans le flux classique et c'est
  /// le voyageur qui règle la commission Yadony. L'expéditeur n'a rien à payer
  /// dans l'application.
  bool get isAwaitingCashSettlement => status == 'PENDING';

  /// C'est à moi de régler la commission Yadony : accord en espèces, vu par le
  /// voyageur (FLUTTER-H7). Le fil porte alors le bouton de règlement.
  bool get needsMyCommissionSettlement =>
      isAwaitingCashSettlement && isTravelerView;

  /// Commission Yadony d'un accord, telle que le serveur la prélèvera : la
  /// différence brut − net (`CashCommissionService.quoteBidCommission`), jamais
  /// un pourcentage recalculé. Nulle sans net (vue expéditeur) ou sans brut.
  double? get travelerCommission {
    final net = netEur;
    if (net == null || proposedGrossEur <= 0) return null;
    final commission = proposedGrossEur - net;
    return commission > 0 ? commission : null;
  }

  /// C'est à moi de payer : accord carte ou mobile money, vu par l'expéditeur.
  bool get needsMyPayment =>
      (isAwaitingCardPayment || isAwaitingMobileMoneyPayment) &&
      !isTravelerView;

  /// Le fil attend un geste de l'autre partie, jamais du lecteur : sa
  /// réponse pendant la discussion (`!myTurn`), le paiement de l'expéditeur
  /// vu par le voyageur, la commission du voyageur vue par l'expéditeur.
  /// Faux pendant une saisie ou un paiement possibles du lecteur, et pour un
  /// fil terminé. L'écran du fil se relit alors seul (recette du 17/12, F1).
  bool get awaitsOtherParty {
    // Achat en ligne payé que le voyageur doit encore confirmer.
    if (isShopping && !isTravelerView && status == 'PAYMENT_ESCROWED') {
      return true;
    }
    if (isFinished) return false;
    if (status == 'NEGOTIATING') return !myTurn;
    return !needsMyPayment && !needsMyCommissionSettlement;
  }
}

/// Ligne de la liste « Discussions de prix » côté trajet.
/// Statuts d'un fil de trajet encore en cours : en discussion, ou accord
/// conclu mais pas encore réglé (carte : l'expéditeur doit payer ; espèces : le
/// voyageur doit régler la commission). Tout autre statut est terminal.
const kBidNegotiationOpenStatuses = {
  'NEGOTIATING',
  'AWAITING_PAYMENT',
  'PENDING',
};

class BidNegotiationSummary {
  final String bidId;
  final String announcementId;
  final String status;
  final int round;
  final bool myTurn;
  final bool hasUnread;
  final double proposedGrossEur;

  /// Net du voyageur sur la dernière proposition (FLUTTER-NS). Servi au seul
  /// voyageur ; nul sinon, la ligne affiche alors [proposedGrossEur].
  final double? proposedNetEur;
  final String currency;
  final String? counterpartyName;
  final String? departureCity;
  final String? arrivalCity;
  final DateTime? departureDate;
  final DateTime? updatedAt;

  /// Point de vue du demandeur : `SENDER` ou `TRAVELER`.
  final String? role;

  /// Fil rangé dans les archives de l'appelant (yadony-back #423). Absent
  /// d'un backend antérieur : `false`.
  final bool archived;

  const BidNegotiationSummary({
    required this.bidId,
    required this.announcementId,
    required this.status,
    this.round = 0,
    this.myTurn = false,
    this.hasUnread = false,
    this.proposedGrossEur = 0,
    this.proposedNetEur,
    this.currency = 'EUR',
    this.counterpartyName,
    this.departureCity,
    this.arrivalCity,
    this.departureDate,
    this.updatedAt,
    this.role,
    this.archived = false,
  });

  factory BidNegotiationSummary.fromJson(Map<String, dynamic> json) =>
      BidNegotiationSummary(
        bidId: json['bidId'] as String,
        announcementId: json['announcementId'] as String,
        status: json['status'] as String,
        round: (json['round'] as num?)?.toInt() ?? 0,
        myTurn: json['myTurn'] as bool? ?? false,
        hasUnread: json['hasUnread'] as bool? ?? false,
        proposedGrossEur: _asDouble(json['proposedGrossEur']) ?? 0,
        proposedNetEur: _asDouble(json['proposedNetEur']),
        currency: json['currency'] as String? ?? 'EUR',
        counterpartyName: json['counterpartyName'] as String?,
        departureCity: json['departureCity'] as String?,
        arrivalCity: json['arrivalCity'] as String?,
        departureDate: _asDate(json['departureDate']),
        updatedAt: _asDate(json['updatedAt']),
        role: json['role'] as String?,
        archived: json['archived'] as bool? ?? false,
      );

  /// Statuts sous lesquels le back liste encore le fil : en discussion, ou
  /// accord conclu mais pas encore réglé (carte : l'expéditeur doit payer ;
  /// espèces : le voyageur doit régler la commission). Une fois payé, le
  /// colis vit dans « Mes colis » et le fil quitte la liste.

  /// La discussion attend encore quelque chose de quelqu'un.
  ///
  /// Aligné sur `BidRepository.findNegotiationsForUser`. L'ancienne règle
  /// (« seul NEGOTIATING reste ouvert ») faisait disparaître le fil de
  /// « Discussions de prix » dès l'acceptation, sans laisser à l'expéditeur
  /// de chemin vers le paiement.
  bool get isClosed => !kBidNegotiationOpenStatuses.contains(status);

  /// Accord conclu, quel que soit l'avancement du colis : payé, remis ou en
  /// route, il ne se lit pas comme une négociation ratée.
  bool get isDealConcluded => BidNegotiation.dealStatuses.contains(status);

  bool get isAwaitingCardPayment => status == 'AWAITING_PAYMENT';

  bool get isAwaitingCashSettlement => status == 'PENDING';

  /// C'est à moi de payer : accord carte, vu par l'expéditeur.
  bool get needsMyPayment => isAwaitingCardPayment && role != 'TRAVELER';

  /// Montant à afficher sur la ligne : le net pour le voyageur quand le
  /// serveur le sert, le brut sinon.
  double get displayAmount => role == 'TRAVELER'
      ? (proposedNetEur ?? proposedGrossEur)
      : proposedGrossEur;
}
