import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/trip_bids_events_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/supplement_request_sheet.dart';
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart'
    show shoppingReceptionWeight;
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Suite proposée par la fiche après une réception enregistrée.
enum ShoppingReceptionFollowUp {
  /// Problème signalé : message, le colis reste accepté.
  problem,

  /// Reçu plus lourd que prévu, supplément ouvert par le serveur : feuille
  /// « Colis reçu » qui propose « Demander un supplément ».
  supplement,

  /// Reçu après le départ du trajet : il partira avec le prochain, il n'est
  /// pas remis.
  deferred,

  /// Reçu et remis au transport.
  received,
}

/// Suite d'une réception [done]. Le poids reçu est celui de la réponse du
/// back (sinon celui saisi), comparé au poids prévu [plannedWeightKg] tel
/// que le compteur l'a prérempli (au pas de 0,5 : 2,3 kg prévus donnent
/// 2,5, qui n'est pas un poids en plus). Le supplément n'est proposé que si
/// le poids prévu est connu (positif) et que le serveur l'ouvre
/// (`supplementRequestAllowed`) : sinon la feuille mènerait à un refus.
/// Jamais en espèces à la livraison (422 `supplement-rail-unsupported`).
ShoppingReceptionFollowUp shoppingReceptionFollowUpFor(
  ShoppingReceptionDone done, {
  required double plannedWeightKg,
}) {
  final shopping = done.bid.shopping;
  if (!done.conform || shopping?.state == ShoppingState.problem) {
    return ShoppingReceptionFollowUp.problem;
  }
  final weight = shopping?.reception?.weightKg ?? done.weightKg;
  final heavier =
      plannedWeightKg > 0 &&
      weight > shoppingReceptionWeight(plannedWeightKg) + 0.001;
  if (heavier &&
      done.bid.supplementRequestAllowed &&
      !shoppingCashOnDelivery(done.bid)) {
    return ShoppingReceptionFollowUp.supplement;
  }
  if (shopping?.state == ShoppingState.receivedDeferred) {
    return ShoppingReceptionFollowUp.deferred;
  }
  return ShoppingReceptionFollowUp.received;
}

/// « Je l'ai reçu » du pied voyageur : ouvre l'écran de réception, puis
/// remplace la fiche par la réponse du back (`BidDetailReplaced`) et dit la
/// suite : supplément proposé quand le colis pèse plus que prévu, « Colis
/// reçu. Il partira avec votre prochain trajet. » pour un colis reporté
/// (jamais « remis »), message de suite après un problème. Un refus 409
/// (colis changé entre-temps) relit la fiche.
///
/// Un second tap (double tap) arrive quand l'écran de réception couvre déjà
/// la fiche : la fiche n'est plus la route courante, rien ne s'ouvre.
///
/// La fiche remplacée change son pied (ou le retire) : la suite part du
/// contexte du navigateur racine, qui survit, avec le `BidBloc` de la fiche
/// lu avant l'ouverture.
///
/// Depuis l'écran du trajet (carte « Colis attendu chez vous »), [announcementId]
/// est celui du trajet : le `BidBloc` de l'écran y porte la liste des colis,
/// pas une fiche, et `BidDetailReplaced` la remplacerait par un détail. La
/// réponse du back n'est pas poussée dans ce bloc : le trajet et ses colis
/// sont relus (`TripBidsEventsService`), la suite est la même. La demande de
/// supplément passe par un `BidBloc` de passage, fermé ensuite, pour la même
/// raison.
Future<void> openShoppingReception(
  BuildContext context,
  BidModel bid, {
  String? announcementId,
}) async {
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
  final fromTrip = announcementId != null;
  final bids = fromTrip ? null : context.read<BidBloc?>();
  final host = Navigator.of(context, rootNavigator: true).context;
  void reloadTrip() {
    if (fromTrip) {
      getItSafe<TripBidsEventsService>()?.notifyChanged(announcementId);
    }
  }

  final outcome = await context.push<ShoppingReceptionOutcome>(
    shoppingReceptionPath(bid.id),
    extra: bid,
  );
  switch (outcome) {
    case null:
      return;
    case ShoppingReceptionStale():
      bids?.add(BidDetailRequested(bid.id));
      reloadTrip();
      return;
    case ShoppingReceptionDone(bid: final received):
      bids?.add(BidDetailReplaced(received));
      reloadTrip();
      if (!host.mounted) return;
      final l = host.l10n;
      switch (shoppingReceptionFollowUpFor(
        outcome,
        plannedWeightKg: bid.displayWeightKg ?? 0,
      )) {
        case ShoppingReceptionFollowUp.problem:
          DonySnackbar.show(
            host,
            message: l.shoppingReceiveProblemSnack(
              shoppingSenderStart(l, received),
            ),
          );
        case ShoppingReceptionFollowUp.deferred:
          DonySnackbar.show(
            host,
            message: l.shoppingReceiveDeferredSnack,
            type: DonySnackbarType.success,
          );
        case ShoppingReceptionFollowUp.received:
          DonySnackbar.show(
            host,
            message: l.shoppingReceiveDoneSnack(shoppingSenderMid(l, received)),
            type: DonySnackbarType.success,
          );
        case ShoppingReceptionFollowUp.supplement:
          final ask = await ShoppingSupplementOfferSheet.show(
            host,
            bid: received,
            plannedWeightKg: bid.displayWeightKg ?? 0,
            weightKg:
                received.shopping?.reception?.weightKg ?? outcome.weightKg,
          );
          if (ask != true || !host.mounted) return;
          // Écran du trajet : un bloc de passage reçoit les relectures de la
          // fiche que la feuille demande, celui de l'écran garde sa liste.
          final detached = fromTrip ? getItSafe<BidBloc>() : null;
          try {
            await openSupplementRequestSheet(
              host,
              received,
              initialReason: BidSupplementReason.extraWeight,
              bidBloc: detached ?? bids,
            );
          } finally {
            if (detached != null) unawaited(detached.close());
            reloadTrip();
          }
      }
  }
}

/// Feuille « Colis reçu » : poids prévu, poids réel, écart, et la
/// proposition de demander un supplément à l'expéditeur, qui peut accepter
/// ou refuser. « Demander un supplément » et « Plus tard » sont empilés dans
/// le pied collant. Rend `true` pour « Demander un supplément ».
abstract final class ShoppingSupplementOfferSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/reception-supplement';

  static Future<bool?> show(
    BuildContext context, {
    required BidModel bid,
    required double plannedWeightKg,
    required double weightKg,
  }) {
    final l = context.l10n;
    return DonyBottomSheet.show<bool>(
      context,
      analyticsName: analyticsName,
      maskReplay: true,
      stickyBottom: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.sm,
          children: [
            DonyButton(
              key: const Key('shopping-supplement-offer-ask'),
              label: l.bidDetailRequestSupplementLabel,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            DonyButton(
              key: const Key('shopping-supplement-offer-later'),
              label: l.commonLater,
              variant: DonyButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
      child: _SupplementOffer(
        bid: bid,
        plannedWeightKg: plannedWeightKg,
        weightKg: weightKg,
      ),
    );
  }
}

class _SupplementOffer extends StatelessWidget {
  const _SupplementOffer({
    required this.bid,
    required this.plannedWeightKg,
    required this.weightKg,
  });

  final BidModel bid;
  final double plannedWeightKg;
  final double weightKg;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shopping = bid.shopping;
    final merchant = (shopping?.merchantName.trim().isNotEmpty ?? false)
        ? shopping!.merchantName.trim()
        : l.shoppingMerchantFallback;
    final deferred = shopping?.state == ShoppingState.receivedDeferred;
    final sender = shoppingSenderMid(l, bid);
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.successLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: DonyIcon('circle-check', color: cs.success, size: 32),
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          Text(
            l.shoppingReceiveOfferTitle,
            textAlign: TextAlign.center,
            style: tt.headlineLarge,
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            deferred
                ? l.shoppingReceiveOfferDeferred
                : l.shoppingReceiveOrderLine(merchant, sender),
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.lg),
          Row(
            spacing: DonySpacing.sm,
            children: [
              Expanded(
                child: _WeightTile(
                  label: l.shoppingReceiveOfferPlanned,
                  value: shoppingKg(l, plannedWeightKg),
                  background: donyInsetCardColor(context),
                  foreground: cs.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: _WeightTile(
                  label: l.shoppingReceiveWeightLabel,
                  value: shoppingKg(l, weightKg),
                  background: cs.warningLight,
                  foreground: cs.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.base),
          Container(
            padding: const EdgeInsets.all(DonySpacing.base),
            decoration: BoxDecoration(
              color: donyInsetCardColor(context),
              borderRadius: BorderRadius.circular(DonyRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.shoppingReceiveOfferHeavier(
                    shoppingKg(l, weightKg - plannedWeightKg),
                  ),
                  style: tt.titleMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.shoppingReceiveOfferBody(sender),
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightTile extends StatelessWidget {
  const _WeightTile({
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
      ),
      child: Column(
        children: [
          Text(label, style: tt.bodySmall?.copyWith(color: foreground)),
          Text(
            value,
            style: tt.headlineLarge?.copyWith(
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
