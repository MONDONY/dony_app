import 'package:dony/core/utils/server_date_time.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:intl/intl.dart';

class ParticipantModel {
  final String id;
  final String name;
  final String? avatarUrl;

  /// L'interlocuteur est joignable (deal actif) : le bouton d'appel s'affiche.
  /// Le numéro n'est plus transmis ici ; il est demandé au tap via
  /// `GET /bids/{bidId}/contact`.
  final bool phoneAvailable;

  /// Rôle affiché en sous-titre du header, tel que servi par le back
  /// ('Voyageur' | 'Expéditeur' | 'Destinataire').
  final String? role;

  final bool kycVerified;

  /// L'interlocuteur détient le badge GP Pro (yadony-back #560).
  final bool gpPro;

  const ParticipantModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.phoneAvailable = false,
    this.role,
    this.kycVerified = false,
    this.gpPro = false,
  });

  factory ParticipantModel.fromJson(Map<String, dynamic> json) =>
      ParticipantModel(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        phoneAvailable: json['phoneAvailable'] as bool? ?? false,
        role: json['role'] as String?,
        kycVerified: json['kycVerified'] as bool? ?? false,
        gpPro: json['gpPro'] as bool? ?? false,
      );

  /// L'interlocuteur est le destinataire du colis : le back sert
  /// « Destinataire » (en dur, jamais traduit) au voyageur d'une conversation
  /// [ConversationModel.kindRecipientTraveler]. « Recipient » est aussi lu
  /// au cas où le back localiserait un jour ce libellé.
  bool get isRecipientRole {
    final value = role?.trim().toLowerCase();
    return value == 'destinataire' || value == 'recipient';
  }

  /// L'interlocuteur est le voyageur du colis : le back sert « Voyageur »
  /// (en dur). « Traveler » est lu au cas où le libellé serait localisé.
  bool get isTravelerRole {
    final value = role?.trim().toLowerCase();
    return value == 'voyageur' || value == 'traveler';
  }

  /// L'interlocuteur est l'expéditeur du colis : le back sert « Expéditeur »
  /// (en dur) au voyageur d'une conversation du colis. « Sender » est lu au cas
  /// où le libellé serait localisé. Un rôle absent (ancien back) n'en est pas un.
  bool get isSenderRole {
    final value = role?.trim().toLowerCase();
    const senderRoles = {'expéditeur', 'expediteur', 'sender'}; // i18n-ignore
    return senderRoles.contains(value);
  }
}

class ConversationModel {
  final String id;

  /// Commande rattachée. Nulle pour une conversation [kindInquiry] : une
  /// question avant réservation n'a pas encore de bid.
  final String? bidId;

  /// Annonce de la question ([kindInquiry]) ; nulle pour les autres types.
  final String? announcementId;

  /// Nombre de messages que le demandeur peut envoyer avant réservation
  /// ([kindInquiry]). Nul sur les autres types, sur un fil levé ou un ancien
  /// back ; une valeur nulle ou négative est lue comme
  /// [defaultInquiryMessageLimit].
  final int? inquiryMessageLimit;

  /// Plafond de messages du demandeur quand le back ne le sert pas (même
  /// valeur que `InquiryPolicy.MESSAGE_LIMIT` du back).
  static const defaultInquiryMessageLimit = 10;

  /// Quota levé : le demandeur a créé une demande sur ce trajet, le fil passe
  /// en conversation de réservation et ses messages ne sont plus comptés. Le
  /// back le reverrouille si cette demande se termine sans avoir été
  /// acceptée. Faux par défaut.
  final bool inquiryQuotaLifted;
  final String firestoreConversationId;
  final ParticipantModel otherParticipant;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final bool hasUnread;
  final int unreadCount;
  // Trip metadata — populated by backend
  final String? tripOrigin;
  final String? tripDestination;
  final DateTime? tripDate;
  final double? tripWeightKg;
  // BID_ACCEPTED | DELIVERY_CONFIRMED | TRIP_CANCELLED
  final String? bidStatus;
  // True when the other party deleted: current user can read but not send
  final bool readOnly;
  // True when the current user deleted their own copy (restorable)
  final bool deletedBySelf;

  /// Type de conversation : [kindSenderTraveler] (expéditeur ↔ voyageur, une
  /// par bid) ou [kindRecipientTraveler] (voyageur ↔ destinataire rattaché,
  /// lot 3C). Un back antérieur ne sert pas le champ : c'est alors une
  /// conversation expéditeur ↔ voyageur.
  final String kind;

  static const kindSenderTraveler = 'SENDER_TRAVELER';
  static const kindRecipientTraveler = 'RECIPIENT_TRAVELER';
  static const kindInquiry = 'INQUIRY';

  /// Côté de l'utilisateur courant dans une conversation
  /// [kindRecipientTraveler] : `TRAVELER` ou `RECIPIENT`, `null` pour une
  /// conversation expéditeur ↔ voyageur ou sur un back antérieur.
  final String? viewerRole;

  static const viewerRoleTraveler = 'TRAVELER';
  static const viewerRoleRecipient = 'RECIPIENT';

  /// Appel audio Yadony possible maintenant (règle du back : commande acceptée
  /// jusqu'à J+3 après livraison, pas de blocage…). Absent sur un ancien back :
  /// faux, et aucun bouton d'appel n'est proposé.
  final bool callAvailable;

  /// Notifications push de ce fil coupées par l'utilisateur courant
  /// (`POST /conversations/{id}/mute`). Préférence personnelle, invisible
  /// pour l'autre participant : les non-lus restent comptés et les appels
  /// sonnent toujours. Sans rapport avec la coupure de messagerie posée par
  /// un administrateur (`UserModel.isMessagingMuted`). Absent sur un ancien
  /// back : faux.
  final bool notificationsMuted;

  /// Photos permises maintenant dans ce fil (FLUTTER-B4) : demande acceptée
  /// et payée, jusqu'à J+3 après la livraison, conversation ouverte, aucun
  /// blocage ni coupure de messagerie. Calculé par le back à chaque lecture.
  /// Absent sur un ancien back : faux, le trombone reste grisé — repli sûr,
  /// l'ancien back n'a pas l'endpoint d'envoi.
  final bool mediaAllowed;

  /// Messages vocaux permis maintenant. Un achat en ligne ouvre les photos dès
  /// la demande et les vocaux une fois le transport payé. Nul sur un ancien
  /// back, qui ne les sépare pas : [mediaAllowed] vaut alors pour les deux.
  final bool? voiceAllowed;

  /// Nature du colis : `STANDARD` ou [parcelKindShopping]. Nulle sans colis ou
  /// sur un ancien back.
  final String? parcelKind;

  static const parcelKindShopping = 'SHOPPING';

  /// Statut brut du colis (`PENDING`, `ACCEPTED`, `HANDED_OVER`,
  /// `IN_TRANSIT`, `ARRIVED`, `COMPLETED`, `CANCELLED`…) pour le badge d'état
  /// de la liste (FLUTTER-EZ). Distinct de [bidStatus], code dérivé qui pilote
  /// filtres et bandeaux. Absent sur un ancien back : pas de badge.
  final String? parcelStatus;

  /// Retour du colis à l'expéditeur en cours (annulation après remise, colis
  /// pas encore rendu). Absent sur un ancien back : faux.
  final bool returnPending;

  /// Livraison du colis (UTC), nulle tant qu'il n'est pas livré. Absente
  /// sur un ancien back.
  final DateTime? deliveredAt;

  /// Date prévue d'effacement des messages et photos du fil (livraison
  /// + 3 jours, UTC). Nulle tant que le colis n'est pas livré, ou sur un
  /// ancien back : le bandeau donne alors la règle sans date.
  final DateTime? messagesPurgeAt;

  /// Messages et photos déjà effacés, 3 jours après la livraison : le fil
  /// est vide et fermé à l'écriture (règles Firestore). Faux sur un ancien
  /// back.
  final bool messagesPurged;

  const ConversationModel({
    required this.id,
    this.bidId,
    this.announcementId,
    this.inquiryMessageLimit,
    this.inquiryQuotaLifted = false,
    required this.firestoreConversationId,
    required this.otherParticipant,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.hasUnread = false,
    this.unreadCount = 0,
    this.tripOrigin,
    this.tripDestination,
    this.tripDate,
    this.tripWeightKg,
    this.bidStatus,
    this.readOnly = false,
    this.deletedBySelf = false,
    this.kind = kindSenderTraveler,
    this.viewerRole,
    this.callAvailable = false,
    this.notificationsMuted = false,
    this.mediaAllowed = false,
    this.voiceAllowed,
    this.parcelKind,
    this.parcelStatus,
    this.returnPending = false,
    this.deliveredAt,
    this.messagesPurgeAt,
    this.messagesPurged = false,
  });

  /// Question posée avant réservation, sans bid.
  bool get isInquiry => kind == kindInquiry;

  /// Question posée à un GP Pro sans trajet lié (lot C) : le back n'envoie
  /// pas d'`announcementId`. Une demande sur l'un de ses trajets la promeut
  /// en conversation de réservation.
  bool get isGpProInquiry => isInquiry && announcementId == null;

  /// Question dont l'expéditeur est encore soumis au quota de messages.
  bool get inquiryLimited => isInquiry && !inquiryQuotaLifted;

  /// Plus rien ne peut s'écrire dans ce fil : l'autre partie l'a quitté, ou
  /// ses messages ont été effacés après la livraison.
  bool get isWriteClosed => readOnly || messagesPurged;

  /// Le voyageur n'a pas encore répondu à la demande de cette conversation de
  /// colis : la barre Accepter / Refuser s'affiche dans le chat. Faux côté
  /// expéditeur, pour une question avant réservation, la conversation
  /// destinataire, une négociation de prix (`NEGOTIATING`) ou un fil fermé.
  /// Un back ancien qui ne sert ni `parcelStatus` ni rôle ne l'allume jamais.
  bool get awaitsTravelerDecision =>
      kind == kindSenderTraveler &&
      bidId != null &&
      otherParticipant.isSenderRole &&
      !isWriteClosed &&
      (parcelStatus == 'PENDING' || parcelStatus == 'PAYMENT_ESCROWED');

  /// Conversation expéditeur ↔ voyageur d'un achat en ligne : elle s'ouvre avec
  /// sa demande (résumé, prix, décision). Faux sur un ancien back, qui ne dit
  /// pas la nature du colis.
  bool get isShoppingDeal =>
      parcelKind == parcelKindShopping &&
      kind == kindSenderTraveler &&
      bidId != null;

  /// Conversation séparée voyageur ↔ destinataire : l'expéditeur n'y est pas,
  /// le numéro n'y est jamais révélé.
  bool get isRecipientConversation => kind == kindRecipientTraveler;

  /// Colis livré ou annulé : cible du raccourci « Sélectionner les
  /// terminées » (FLUTTER-M4). Lu sur [bidStatus] (`DELIVERY_CONFIRMED`,
  /// `TRIP_CANCELLED`), à défaut sur [parcelStatus]. Un retour de colis en
  /// cours n'est pas terminé : on se parle encore pour le rendre. Rien n'est
  /// retiré d'office, c'est l'utilisateur qui choisit d'agir sur ces fils.
  bool get isFinished {
    if (returnPending) return false;
    return switch (bidStatus) {
      'DELIVERY_CONFIRMED' || 'TRIP_CANCELLED' => true,
      _ => parcelStatus == 'COMPLETED' || parcelStatus == 'CANCELLED',
    };
  }

  /// L'utilisateur courant est le destinataire de cette conversation
  /// voyageur ↔ destinataire. [viewerRole] fait foi quand le back le sert.
  /// Sinon (back antérieur), on le déduit du rôle de l'autre participant :
  /// un interlocuteur « Destinataire » signifie que l'on est le voyageur ;
  /// tout autre rôle (« Voyageur », ou absent), que l'on est le destinataire.
  bool get viewerIsRecipient {
    if (!isRecipientConversation) return false;
    return switch (viewerRole) {
      viewerRoleRecipient => true,
      viewerRoleTraveler => false,
      _ => !otherParticipant.isRecipientRole,
    };
  }

  /// Formatted trip label for display, e.g. "Paris → Dakar · 12 jan · 5 kg"
  String? get tripLabel {
    if (tripOrigin == null || tripDestination == null) return null;
    final parts = <String>['$tripOrigin → $tripDestination'];
    if (tripDate != null) {
      parts.add(DateFormat.MMMd(AppL10n.localeName).format(tripDate!));
    }
    if (tripWeightKg != null) {
      parts.add('${tripWeightKg!.toStringAsFixed(0)} kg');
    }
    return parts.join(' · ');
  }

  ConversationModel copyWith({
    bool? hasUnread,
    int? unreadCount,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    bool? readOnly,
    bool? notificationsMuted,
    bool? mediaAllowed,
  }) => ConversationModel(
    id: id,
    bidId: bidId,
    announcementId: announcementId,
    inquiryMessageLimit: inquiryMessageLimit,
    inquiryQuotaLifted: inquiryQuotaLifted,
    firestoreConversationId: firestoreConversationId,
    otherParticipant: otherParticipant,
    lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    hasUnread: hasUnread ?? this.hasUnread,
    unreadCount: unreadCount ?? this.unreadCount,
    tripOrigin: tripOrigin,
    tripDestination: tripDestination,
    tripDate: tripDate,
    tripWeightKg: tripWeightKg,
    bidStatus: bidStatus,
    readOnly: readOnly ?? this.readOnly,
    deletedBySelf: deletedBySelf,
    kind: kind,
    viewerRole: viewerRole,
    callAvailable: callAvailable,
    notificationsMuted: notificationsMuted ?? this.notificationsMuted,
    mediaAllowed: mediaAllowed ?? this.mediaAllowed,
    voiceAllowed: voiceAllowed,
    parcelKind: parcelKind,
    parcelStatus: parcelStatus,
    returnPending: returnPending,
    deliveredAt: deliveredAt,
    messagesPurgeAt: messagesPurgeAt,
    messagesPurged: messagesPurged,
  );

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      ConversationModel(
        id: json['id'] as String,
        bidId: json['bidId'] as String?,
        announcementId: json['announcementId'] as String?,
        inquiryMessageLimit: _inquiryLimit(json['inquiryMessageLimit']),
        inquiryQuotaLifted: json['inquiryQuotaLifted'] == true,
        firestoreConversationId: json['firestoreConversationId'] as String,
        otherParticipant: ParticipantModel.fromJson(
          json['otherParticipant'] as Map<String, dynamic>,
        ),
        lastMessagePreview: json['lastMessagePreview'] as String?,
        lastMessageAt: json['lastMessageAt'] != null
            ? DateTime.tryParse(json['lastMessageAt'] as String)
            : null,
        hasUnread: json['hasUnread'] as bool? ?? false,
        unreadCount: json['unreadCount'] as int? ?? 0,
        tripOrigin: json['tripOrigin'] as String?,
        tripDestination: json['tripDestination'] as String?,
        tripDate: json['tripDate'] != null
            ? DateTime.tryParse(json['tripDate'] as String)
            : null,
        tripWeightKg: (json['tripWeightKg'] as num?)?.toDouble(),
        bidStatus: json['bidStatus'] as String?,
        readOnly: json['readOnly'] as bool? ?? false,
        deletedBySelf: json['deletedBySelf'] as bool? ?? false,
        kind: switch (json['kind']) {
          final String value when value.trim().isNotEmpty => value.trim(),
          _ => kindSenderTraveler,
        },
        viewerRole: switch (json['viewerRole']) {
          final String value when value.trim().isNotEmpty =>
            value.trim().toUpperCase(),
          _ => null,
        },
        callAvailable: json['callAvailable'] == true,
        notificationsMuted: json['notificationsMuted'] == true,
        mediaAllowed: json['mediaAllowed'] == true,
        voiceAllowed: switch (json['voiceAllowed']) {
          final bool value => value,
          _ => null,
        },
        parcelKind: switch (json['parcelKind']) {
          final String value when value.trim().isNotEmpty =>
            value.trim().toUpperCase(),
          _ => null,
        },
        parcelStatus: switch (json['parcelStatus']) {
          final String value when value.trim().isNotEmpty =>
            value.trim().toUpperCase(),
          _ => null,
        },
        returnPending: json['returnPending'] == true,
        deliveredAt: _serverDate(json['deliveredAt']),
        messagesPurgeAt: _serverDate(json['messagesPurgeAt']),
        messagesPurged: json['messagesPurged'] == true,
      );

  /// Plafond servi par le back, borné : une valeur nulle ou négative ferait
  /// lever `clamp` dans le compteur.
  static int? _inquiryLimit(Object? value) {
    final limit = value is num ? value.toInt() : null;
    if (limit == null) return null;
    return limit > 0 ? limit : defaultInquiryMessageLimit;
  }

  static DateTime? _serverDate(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    try {
      return parseServerDateTime(value);
    } on FormatException {
      return null;
    }
  }
}
