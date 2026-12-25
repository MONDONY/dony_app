import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_properties.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/bid_content_category.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod, BidPaymentMethodApi;
import 'package:dony/features/matching/data/models/bid_negotiation.dart'
    show kBidNegotiationOpenStatuses;
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart'
    show shoppingParcelCreatedProperties, shoppingVitrineAnalyticsCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show shoppingTransportMethods;
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Code d'un 403 « le voyageur n'accepte que les profils vérifiés ».
const String kContactKycRequiredCode = 'contact-kyc-required';

/// Images d'articles envoyées en même temps (comme le préremplissage du
/// lot 2b).
const int kShoppingProposalUploadConcurrency = 3;

/// Saisie de « Réserver », lue par [ShoppingProposalCubit.submit].
///
/// [method] vient de [ShoppingProposalCubit.methodsFor].
@immutable
class ShoppingProposalForm {
  const ShoppingProposalForm({
    required this.draft,
    required this.trip,
    required this.deliveryDate,
    required this.weightKg,
    required this.proposedTotal,
    required this.parcelValue,
    required this.customsAccepted,
    required this.method,
    required this.recipient,
    this.weightByHand = false,
    this.priceOffered = false,
    this.message,
  });

  final ShoppingCartDraft draft;
  final AnnouncementModel trip;
  final DateTime deliveryDate;
  final double weightKg;

  /// Prix du transport proposé, frais de service inclus, dans la devise du
  /// trajet.
  final double proposedTotal;

  /// Valeur de la commande, dans la devise du trajet.
  final double parcelValue;
  final bool customsAccepted;
  final BidPaymentMethod method;

  /// Un compte Yadony, ou un nom et un téléphone.
  final ShoppingRecipient recipient;

  /// Ce que le client a changé de lui-même, pour les mesures : le poids
  /// proposé, et le prix du voyageur.
  final bool weightByHand;
  final bool priceOffered;

  /// Mot du client pour le voyageur, nul s'il n'a rien écrit : il ouvre la
  /// discussion. Jamais mesuré.
  final String? message;

  /// Jamais un nom, un téléphone, un prix ni le mot du client.
  @override
  String toString() =>
      'ShoppingProposalForm(${draft.merchantCode ?? 'other'}, '
      'trip: ${trip.id}, method: ${method.apiValue})';
}

sealed class ShoppingProposalState {
  const ShoppingProposalState();
}

/// Saisie en cours, rien n'est parti.
final class ShoppingProposalIdle extends ShoppingProposalState {
  const ShoppingProposalIdle();
}

/// Images puis proposition en cours d'envoi.
final class ShoppingProposalSending extends ShoppingProposalState {
  const ShoppingProposalSending();
}

/// Proposition créée : le fil de négociation [bidId] s'ouvre.
final class ShoppingProposalSent extends ShoppingProposalState {
  const ShoppingProposalSent(this.bidId);
  final String bidId;
}

/// Proposition refusée. [refusal] : refus propre au lot 3 (les dates
/// `shopping-delivery-too-late` et `shopping-delivery-in-past` comptent
/// comme `deliveryOutdated`), nul pour une autre erreur (catalogue
/// habituel). [alreadyBid] : 409 `already-bid`, une proposition est déjà en
/// cours sur ce trajet. [existingBidId] : fil existant à ouvrir (accord qui
/// attend le paiement, ou proposition déjà en cours), s'il a pu être
/// retrouvé. [kycRequired] : le voyageur n'accepte que les profils vérifiés
/// (403 `contact-kyc-required`).
final class ShoppingProposalFailed extends ShoppingProposalState {
  const ShoppingProposalFailed(
    this.error, {
    this.refusal,
    this.existingBidId,
    this.kycRequired = false,
    this.alreadyBid = false,
  });

  final AppException error;
  final ShoppingProposalRefusal? refusal;
  final String? existingBidId;
  final bool kycRequired;
  final bool alreadyBid;
}

/// Code d'un 409 « une demande est déjà en cours sur ce trajet ».
const String kAlreadyBidCode = 'already-bid';

/// Dates refusées à la création, traitées comme une date périmée : retour à
/// la vue des voyageurs, qui se relit.
const Set<String> kShoppingProposalOutdatedDateCodes = {
  'shopping-delivery-too-late',
  'shopping-delivery-in-past',
};

/// Envoie la demande de « Réserver » : une proposition de prix au voyageur
/// SANS AUCUN paiement (`POST /announcements/{id}/bids/negotiation` avec le
/// bloc `shopping`, et le mot du client s'il en a écrit un). Le transport se paie après l'accord du voyageur, depuis
/// le fil (carte ou mobile money), ou en espèces à la livraison, par la
/// personne qui reçoit le colis. Jamais `/bids/checkout`, jamais la feuille
/// Stripe, jamais un dépôt mobile money ici.
class ShoppingProposalCubit extends Cubit<ShoppingProposalState> {
  ShoppingProposalCubit(
    this._negotiations,
    this._shopping,
    this._analytics, {
    ShoppingImageFetcher? images,
  }) : _images = images,
       super(const ShoppingProposalIdle());

  final BidNegotiationRepository _negotiations;
  final ShoppingRepository _shopping;
  final AnalyticsService _analytics;

  /// Retélécharge les images d'un brouillon refait depuis un colis
  /// ([ShoppingItemSource.parcel]) ; sans lui, ces articles partent sans
  /// image.
  final ShoppingImageFetcher? _images;

  /// Images retéléchargées, par article : gardées pour un nouvel essai,
  /// effacées après l'envoi.
  final _downloadedPaths = <String, String>{};

  /// Clés des images déjà téléversées, par article : un nouvel essai après
  /// un refus ne les renvoie pas (quota de photos).
  final _uploadedKeys = <String, String>{};

  /// Chemins réellement téléversés, par article : effacés du téléphone après
  /// l'envoi, même quand la sélection a changé d'image depuis le brouillon.
  final _uploadedPaths = <String, String>{};

  /// Moyens proposés pour le transport : carte et mobile money acceptés par
  /// le trajet dans sa devise, puis les espèces à la livraison, en dernier,
  /// seulement si le trajet les accepte et que le back les autorise
  /// ([ShoppingConfig.cashAllowed] : absent d'un back antérieur, aucune
  /// espèce).
  static List<BidPaymentMethod> methodsFor(AnnouncementModel trip) =>
      shoppingTransportMethods(trip, cashAllowed: shoppingConfig().cashAllowed);

  /// Articles du brouillon qui peuvent partir (`shoppingItemDetailsOf`).
  static List<ShoppingSelectionItem> sendableItems(ShoppingCartDraft draft) => [
    for (final item in draft.items)
      if (shoppingItemDetailsOf(item) != null) item,
  ].take(ShoppingSelectionStore.maxItems).toList();

  Future<void> submit(ShoppingProposalForm form) async {
    if (state is ShoppingProposalSending || isClosed) return;
    // Garde-fou : jamais un moyen qui n'est pas proposé (les espèces d'un back
    // qui ne les autorise pas), même si l'écran en envoyait un.
    if (!methodsFor(form.trip).contains(form.method)) return;
    final items = sendableItems(form.draft);
    if (items.isEmpty) return;
    emit(const ShoppingProposalSending());

    final keys = await _uploadImages(items);
    if (isClosed) return;
    final details = [
      for (final item in items)
        ?shoppingItemDetailsOf(item, imageKey: keys[item.localId]),
    ];
    final shopping = ShoppingDetails(
      merchantCode: shoppingVitrineAnalyticsCode(form.draft.merchantCode),
      merchantName: _merchantName(form.draft, items),
      expectedDeliveryDate: form.deliveryDate,
      items: details,
    );
    try {
      final negotiation = await _negotiations.propose(
        announcementId: form.trip.id,
        weightKg: form.weightKg,
        description: joinBidContentCategories([
          for (final d in details) '${d.quantity} × ${d.name}',
        ]),
        contentCategory: joinBidContentCategories({
          for (final d in details) d.name.replaceAll(',', ' ').trim(),
        }),
        recipientName: form.recipient.name,
        recipientPhone: form.recipient.phone,
        recipientUsername: form.recipient.username,
        proposedTotalEur: form.proposedTotal,
        paymentMethod: form.method,
        parcelValue: form.parcelValue,
        customsRiskAcknowledged: form.customsAccepted,
        shopping: shopping,
        message: form.message,
      );
      // La proposition existe côté serveur, même si l'écran a été quitté
      // pendant l'envoi : sélection et mesures suivent toujours.
      _afterSent(items, [
        for (final i in items) ...[
          ?_uploadedPaths[i.localId],
          ?_downloadedPaths[i.localId],
        ],
      ]);
      _forgetChoice(form.trip.id);
      ShoppingReservationMemory.forget(
        ShoppingReservationMemory.keyOf(form.draft),
      );
      _logSent(form, shopping, negotiation.bidId);
      if (isClosed) return;
      // Écran encore ouvert seulement : fermé par une déconnexion, il écrirait
      // une personne du compte parti dans la mémoire du suivant.
      ShoppingReservationMemory.rememberSent(
        form.trip.arrivalCountryCode,
        recipient: form.recipient,
        method: form.method,
      );
      emit(ShoppingProposalSent(negotiation.bidId));
    } on Object catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      final code = error.code;
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingProposalFailed,
          properties: {'code': code == null || code.isEmpty ? 'unknown' : code},
        ),
      );
      final refusal =
          shoppingProposalRefusalOf(e) ??
          (kShoppingProposalOutdatedDateCodes.contains(code)
              ? ShoppingProposalRefusal.deliveryOutdated
              : null);
      final alreadyBid = refusal == null && code == kAlreadyBidCode;
      // Une demande existe déjà sur ce trajet (envoi réussi mais mal reçu,
      // accord à payer) : le voyageur choisi a servi.
      if (alreadyBid || refusal == ShoppingProposalRefusal.agreementPending) {
        _forgetChoice(form.trip.id);
      }
      String? existing;
      if (refusal == ShoppingProposalRefusal.agreementPending) {
        existing = await _existingThread(form.trip.id, const {
          'AWAITING_PAYMENT',
        });
        if (isClosed) return;
      } else if (alreadyBid) {
        existing = await _existingThread(
          form.trip.id,
          kBidNegotiationOpenStatuses,
        );
        if (isClosed) return;
      }
      emit(
        ShoppingProposalFailed(
          error,
          refusal: refusal,
          existingBidId: existing,
          kycRequired: code == kContactKycRequiredCode,
          alreadyBid: alreadyBid,
        ),
      );
    }
  }

  /// Le voyageur choisi a sa demande : l'accueil Shopping en propose un autre,
  /// sans dire que celui-ci « n'est plus disponible ».
  static void _forgetChoice(String tripId) {
    if (ShoppingTripChoiceStore.value?.tripId == tripId) {
      ShoppingTripChoiceStore.clear();
    }
  }

  /// Erreur affichée : la saisie reste, l'écran redevient envoyable.
  void acknowledgeError() {
    if (isClosed || state is! ShoppingProposalFailed) return;
    emit(const ShoppingProposalIdle());
  }

  /// Nom de la boutique : celui de la vitrine, sinon celui des articles d'un
  /// autre site, coupé à la limite du back.
  static String _merchantName(
    ShoppingCartDraft draft,
    List<ShoppingSelectionItem> items,
  ) {
    var name = draft.merchantName?.trim() ?? '';
    if (name.isEmpty) name = items.first.merchantName.trim();
    if (name.isEmpty) name = draft.merchantKey;
    return name.length > kShoppingMerchantNameMaxLength
        ? name.substring(0, kShoppingMerchantNameMaxLength).trim()
        : name;
  }

  /// Mesures d'une proposition partie : celle de l'écran, puis les deux du
  /// chemin de proposition de prix (`BidNegotiationBloc._onPropose`), pour
  /// garder les entonnoirs Shopping et négociation complets.
  void _logSent(
    ShoppingProposalForm form,
    ShoppingDetails shopping,
    String bidId,
  ) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingProposalSent,
        properties: {
          'items': shopping.items.length,
          'merchants': 1,
          'method': _methodCode(form.method),
          'weight_by_hand': form.weightByHand,
          'price_offered': form.priceOffered,
          'bid_id': bidId,
        },
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripNegotiationProposed,
        properties: {
          'announcement_id': form.trip.id,
          'has_custom_items': false,
          'custom_item_count': 0,
          'payment_method': form.method.apiValue,
          'parcel_kind': 'shopping',
        },
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingParcelCreated,
        properties: shoppingParcelCreatedProperties(
          shopping,
          weight: form.weightKg,
        ),
      ),
    );
  }

  static String _methodCode(BidPaymentMethod method) => switch (method) {
    BidPaymentMethod.mobileMoney => AnalyticsPaymentMethod.mobileMoney,
    BidPaymentMethod.cash => AnalyticsPaymentMethod.cash,
    _ => AnalyticsPaymentMethod.card,
  };

  /// Image locale de [item] : celle du téléphone, ou, pour un article repris
  /// d'un colis, celle du back retéléchargée (adresse signée d'une heure).
  /// Nulle sans image ou si le téléchargement échoue (mesuré).
  Future<String?> _localImage(ShoppingSelectionItem item) async {
    final path = item.localImagePath ?? _downloadedPaths[item.localId];
    if (path != null) return path;
    final url = item.imageSourceUrl;
    final images = _images;
    if (item.source != ShoppingItemSource.parcel ||
        url == null ||
        images == null) {
      return null;
    }
    switch (await images.fetch(url, localId: item.localId)) {
      case ShoppingImageFetched(:final path):
        _downloadedPaths[item.localId] = path;
        return path;
      case ShoppingImageFetchFailed(:final reason):
        _logImageFailed(item, reason.name);
        return null;
    }
  }

  void _logImageFailed(ShoppingSelectionItem item, String reason) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.shoppingSelectionImageFailed,
      properties: {
        'merchant': ?shoppingVitrineAnalyticsCode(item.merchantCode),
        'reason': reason,
      },
    ),
  );

  /// Téléverse les images des articles, quelques-unes à la fois. Un échec
  /// laisse l'article sans image : la proposition part quand même.
  Future<Map<String, String>> _uploadImages(
    List<ShoppingSelectionItem> items,
  ) async {
    final keys = <String, String>{
      for (final i in items) i.localId: ?_uploadedKeys[i.localId],
    };
    final queue = [
      for (final i in items)
        if ((i.localImagePath != null ||
                i.source == ShoppingItemSource.parcel) &&
            !keys.containsKey(i.localId))
          _withCurrentImage(i),
    ];
    var next = 0;
    Future<void> worker() async {
      while (next < queue.length && !isClosed) {
        final item = queue[next++];
        try {
          final path = await _localImage(item);
          if (isClosed) break;
          if (path == null || !File(path).existsSync()) continue;
          final key = await _shopping.uploadItemImage(path);
          keys[item.localId] = key;
          _uploadedKeys[item.localId] = key;
          _uploadedPaths[item.localId] = path;
        } on Object catch (_) {
          _logImageFailed(item, 'upload');
        }
      }
    }

    await Future.wait([
      for (
        var w = 0;
        w < math.min(kShoppingProposalUploadConcurrency, queue.length);
        w++
      )
        worker(),
    ]);
    return keys;
  }

  /// Image que la sélection garde maintenant (téléchargée après « Trouver
  /// un voyageur ») plutôt que celle de la copie figée du brouillon.
  static ShoppingSelectionItem _withCurrentImage(ShoppingSelectionItem item) {
    final path = ShoppingSelectionStore.byLocalId(item.localId)?.localImagePath;
    if (path == null || path == item.localImagePath) return item;
    return item.copyWith(localImagePath: path);
  }

  /// Proposition partie : ses articles quittent la sélection, leurs images
  /// sont effacées du téléphone (celles du brouillon et celles réellement
  /// téléversées, [uploadedPaths]).
  static void _afterSent(
    List<ShoppingSelectionItem> items,
    List<String> uploadedPaths,
  ) {
    ShoppingSelectionStore.removeAll([for (final i in items) i.localId]);
    final paths = {
      for (final item in items) ?item.localImagePath,
      ...uploadedPaths,
    };
    for (final path in paths) {
      try {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      } on Object catch (_) {
        // Rien à faire : le dossier est vidé à la déconnexion.
      }
    }
  }

  /// Fil de l'expéditeur sur ce trajet dans l'un des [statuses], pour
  /// l'ouvrir après un 409 (`shopping-agreement-pending` : accord qui attend
  /// le paiement ; `already-bid` : proposition déjà en cours). Nul si la
  /// liste ne se lit pas ou ne le contient pas.
  Future<String?> _existingThread(
    String announcementId,
    Set<String> statuses,
  ) async {
    try {
      final threads = await _negotiations.myNegotiations();
      for (final t in threads) {
        if (t.announcementId == announcementId && statuses.contains(t.status)) {
          return t.bidId;
        }
      }
    } on Object catch (_) {
      // Liste illisible : le message seul, retour à la vue des voyageurs.
    }
    return null;
  }
}
