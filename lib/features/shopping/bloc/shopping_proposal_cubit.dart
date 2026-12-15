import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_properties.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/bid_content_category.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod, BidPaymentMethodApi;
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart'
    show shoppingVitrineAnalyticsCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show shoppingTransportMethods;
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Code d'un 403 « le voyageur n'accepte que les profils vérifiés ».
const String kContactKycRequiredCode = 'contact-kyc-required';

/// Images d'articles envoyées en même temps (comme le préremplissage du
/// lot 2b).
const int kShoppingProposalUploadConcurrency = 3;

/// Saisie de « Proposer ma commande », lue par [ShoppingProposalCubit.submit].
///
/// Le destinataire est soit un compte Yadony ([recipientUsername]), soit un
/// nom et un téléphone. [method] n'est jamais les espèces (refusées pour un
/// achat en ligne).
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
    this.recipientName,
    this.recipientPhone,
    this.recipientUsername,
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
  final String? recipientName;
  final String? recipientPhone;
  final String? recipientUsername;

  /// Jamais un nom, un téléphone ni un prix.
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

/// Proposition refusée. [refusal] : refus propre au lot 3, nul pour une
/// autre erreur (catalogue habituel). [existingBidId] : fil où un accord
/// attend déjà le paiement (409 `shopping-agreement-pending`), s'il a pu
/// être retrouvé. [kycRequired] : le voyageur n'accepte que les profils
/// vérifiés (403 `contact-kyc-required`).
final class ShoppingProposalFailed extends ShoppingProposalState {
  const ShoppingProposalFailed(
    this.error, {
    this.refusal,
    this.existingBidId,
    this.kycRequired = false,
  });

  final AppException error;
  final ShoppingProposalRefusal? refusal;
  final String? existingBidId;
  final bool kycRequired;
}

/// Envoie « Proposer ma commande » : une proposition de prix au voyageur
/// SANS AUCUN paiement (`POST /announcements/{id}/bids/negotiation` avec le
/// bloc `shopping`). Le transport se paie après l'accord du voyageur, depuis
/// le fil (carte ou mobile money). Jamais `/bids/checkout`, jamais la
/// feuille Stripe, jamais un dépôt mobile money ici.
class ShoppingProposalCubit extends Cubit<ShoppingProposalState> {
  ShoppingProposalCubit(this._negotiations, this._shopping, this._analytics)
    : super(const ShoppingProposalIdle());

  final BidNegotiationRepository _negotiations;
  final ShoppingRepository _shopping;
  final AnalyticsService _analytics;

  /// Moyens proposés pour le transport : carte et mobile money acceptés par
  /// le trajet dans sa devise, JAMAIS les espèces.
  static List<BidPaymentMethod> methodsFor(AnnouncementModel trip) =>
      shoppingTransportMethods(trip);

  /// Articles du brouillon qui peuvent partir (`shoppingItemDetailsOf`).
  static List<ShoppingSelectionItem> sendableItems(ShoppingCartDraft draft) => [
    for (final item in draft.items)
      if (shoppingItemDetailsOf(item) != null) item,
  ].take(ShoppingSelectionStore.maxItems).toList();

  Future<void> submit(ShoppingProposalForm form) async {
    if (state is ShoppingProposalSending || isClosed) return;
    // Garde-fou : jamais d'espèces, même si l'écran en proposait.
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
        recipientName: form.recipientUsername == null
            ? form.recipientName?.trim()
            : null,
        recipientPhone: form.recipientUsername == null
            ? form.recipientPhone?.trim()
            : null,
        recipientUsername: form.recipientUsername,
        proposedTotalEur: form.proposedTotal,
        paymentMethod: form.method,
        parcelValue: form.parcelValue,
        customsRiskAcknowledged: form.customsAccepted,
        shopping: shopping,
      );
      if (isClosed) return;
      _afterSent(form.draft, items);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingProposalSent,
          properties: {
            'items': details.length,
            'merchants': 1,
            'method': _methodCode(form.method),
          },
        ),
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
      final refusal = shoppingProposalRefusalOf(e);
      String? existing;
      if (refusal == ShoppingProposalRefusal.agreementPending) {
        existing = await _pendingAgreementBid(form.trip.id);
        if (isClosed) return;
      }
      emit(
        ShoppingProposalFailed(
          error,
          refusal: refusal,
          existingBidId: existing,
          kycRequired: error.code == kContactKycRequiredCode,
        ),
      );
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

  static String _methodCode(BidPaymentMethod method) =>
      method == BidPaymentMethod.mobileMoney
      ? AnalyticsPaymentMethod.mobileMoney
      : AnalyticsPaymentMethod.card;

  /// Téléverse les images des articles, quelques-unes à la fois. Un échec
  /// laisse l'article sans image : la proposition part quand même.
  Future<Map<String, String>> _uploadImages(
    List<ShoppingSelectionItem> items,
  ) async {
    final keys = <String, String>{};
    final queue = [
      for (final i in items)
        if (i.localImagePath != null) _withCurrentImage(i),
    ];
    var next = 0;
    Future<void> worker() async {
      while (next < queue.length && !isClosed) {
        final item = queue[next++];
        final path = item.localImagePath;
        try {
          if (path == null || !File(path).existsSync()) continue;
          keys[item.localId] = await _shopping.uploadItemImage(path);
        } on Object catch (_) {
          unawaited(
            _analytics.logEvent(
              AnalyticsEvents.shoppingSelectionImageFailed,
              properties: {
                'merchant': ?shoppingVitrineAnalyticsCode(item.merchantCode),
                'reason': 'upload',
              },
            ),
          );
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
  /// sont effacées du téléphone (déjà téléversées), puis le brouillon est
  /// vidé s'il n'a pas été remplacé.
  static void _afterSent(
    ShoppingCartDraft draft,
    List<ShoppingSelectionItem> items,
  ) {
    ShoppingSelectionStore.removeAll([for (final i in items) i.localId]);
    for (final item in items) {
      final path = item.localImagePath;
      if (path == null) continue;
      try {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      } on Object catch (_) {
        // Rien à faire : le dossier est vidé à la déconnexion.
      }
    }
    if (identical(ShoppingCartDraftStore.current, draft)) {
      ShoppingCartDraftStore.clear();
    }
  }

  /// Fil de l'expéditeur sur ce trajet dont l'accord attend le paiement,
  /// pour l'ouvrir après un 409 `shopping-agreement-pending`. Nul si la
  /// liste ne se lit pas ou ne le contient pas.
  Future<String?> _pendingAgreementBid(String announcementId) async {
    try {
      final threads = await _negotiations.myNegotiations();
      for (final t in threads) {
        if (t.announcementId == announcementId &&
            t.status == 'AWAITING_PAYMENT') {
          return t.bidId;
        }
      }
    } on Object catch (_) {
      // Liste illisible : le message seul, retour à la vue des voyageurs.
    }
    return null;
  }
}
