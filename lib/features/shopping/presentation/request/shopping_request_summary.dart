import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/domain/shopping_request_steps.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_cash_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_decision_facts.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Résumé épinglé d'une demande d'achat : la boutique, les articles, le départ,
/// le prix du lecteur et l'état. Un toucher le déplie (articles, qui le retire,
/// paiement, et ce que le voyageur doit savoir avant de répondre).
class ShoppingRequestSummary extends StatelessWidget {
  const ShoppingRequestSummary({
    super.key,
    required this.negotiation,
    required this.stage,
    required this.compact,
    required this.open,
    required this.onToggle,
    this.notices = const SizedBox.shrink(),
    this.recipientName,
    this.showParcelLink = false,
    this.ordered = false,
  });

  final BidNegotiation negotiation;
  final ShoppingRequestStage stage;

  /// Clavier ouvert : une seule ligne, sans chevron.
  final bool compact;

  /// Choix du lecteur, nul tant qu'il n'a pas touché le résumé.
  final ValueListenable<bool?> open;
  final ValueChanged<bool> onToggle;

  /// Rappels de la conversation, sous le résumé replié.
  final Widget notices;

  /// Qui retire le colis à l'arrivée, s'il est connu.
  final String? recipientName;

  /// « Voir le colis » : plus rien ne se décide ici.
  final bool showParcelLink;

  /// Une commande est enregistrée chez le marchand.
  final bool ordered;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: Material(
        key: Key('shopping-request-${stage.name}'),
        color: cs.surface,
        shape: Border(bottom: BorderSide(color: cs.outlineVariant)),
        child: ValueListenableBuilder<bool?>(
          valueListenable: open,
          builder: (context, chosen, _) {
            final expanded =
                !compact && (chosen ?? shoppingRequestOpensExpanded(stage));
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _head(context, expanded: expanded),
                // Une seule zone défile : le résumé ne déborde jamais de la
                // place que la discussion lui laisse.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (expanded)
                          Padding(
                            key: const Key('shopping-request-details'),
                            padding: const EdgeInsets.fromLTRB(
                              DonySpacing.base,
                              DonySpacing.xs,
                              DonySpacing.base,
                              DonySpacing.md,
                            ),
                            child: _Details(
                              negotiation: negotiation,
                              recipientName: recipientName,
                            ),
                          ),
                        if (showParcelLink && !compact)
                          _ParcelLink(negotiation),
                        // Gardés montés : la ligne du support ne se relit pas à
                        // chaque ouverture du clavier ou du résumé.
                        Visibility(
                          visible: !compact && !expanded,
                          maintainState: true,
                          child: notices,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _head(BuildContext context, {required bool expanded}) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final n = negotiation;
    final price = shoppingRequestPrice(n);
    final weight = n.weightKg;
    final items = n.shoppingItems.isEmpty
        ? requestMerchant(l, n)
        : l.shoppingSelectionItems(n.shoppingItems.length);
    final departure = n.departureDate;
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.md,
        DonySpacing.sm,
      ),
      child: Row(
        children: [
          ShoppingMerchantLogo(
            code: n.shoppingItems.firstOrNull?.merchantCode,
            size: 36,
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weight == null || weight <= 0
                      ? items
                      : '$items, ${formatWeightKg(l, weight)}',
                  key: const Key('shopping-request-parcel'),
                  // Deux lignes en grand texte seulement.
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (departure != null)
                  Text(
                    l.shoppingDealDeparture(shoppingDayLabel(l, departure)),
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (price != null)
                Text(
                  requestPrice(n, price),
                  key: Key(
                    n.isTravelerView ? 'nego-net-amount' : 'nego-total-amount',
                  ),
                  style: tt.titleLarge?.copyWith(fontFeatures: _tabular),
                ),
              Text(
                ordered && stage == ShoppingRequestStage.booked
                    ? l.shoppingStepOrdered
                    : shoppingRequestStateLabel(l, n, stage),
                key: const Key('shopping-request-state'),
                style: tt.bodySmall?.copyWith(
                  color: shoppingRequestStateColor(cs, stage),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(width: DonySpacing.sm),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : DonyDuration.micro,
              child: DonyIcon(
                'chevron-down',
                size: 18,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
    if (compact) return row;
    return Semantics(
      button: true,
      expanded: expanded,
      hint: expanded ? l.shoppingDealHide : l.shoppingDealShow,
      child: InkWell(
        key: const Key('shopping-request-summary'),
        onTap: () => onToggle(!expanded),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: row,
        ),
      ),
    );
  }
}

/// Le résumé déplié.
class _Details extends StatelessWidget {
  const _Details({required this.negotiation, required this.recipientName});

  final BidNegotiation negotiation;
  final String? recipientName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = negotiation;
    final recipient = recipientName?.trim() ?? '';
    final city = n.arrivalCity;
    final method = n.paymentMethod;
    final capture = n.shoppingCartCaptureUrl?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.sm,
      children: [
        if (n.shoppingItems.isNotEmpty)
          ShoppingItemsList(
            items: n.shoppingItems,
            forTraveler: n.isTravelerView,
            merchantName: n.shoppingMerchantName,
            dense: true,
          )
        else if (capture.isNotEmpty)
          _CartCapture(capture),
        // Avant tout bouton : qui remet les espèces, et combien.
        if (ShoppingCashNotice.shows(n)) ShoppingCashNotice(negotiation: n),
        // Ce que le voyageur engage en acceptant, avant le reste.
        if (ShoppingDecisionFacts.shows(n))
          ShoppingDecisionFacts(negotiation: n),
        if (recipient.isNotEmpty && city != null)
          _Pair(label: l.shoppingReserveRecipient(city), value: recipient),
        if (method != null)
          _Pair(
            label: l.shoppingDealPayment,
            value: switch (method) {
              BidPaymentMethod.cash => l.shoppingReserveByCash,
              BidPaymentMethod.mobileMoney => l.shoppingRequestPayMobileMoney,
              _ => l.shoppingRequestPayCard,
            },
          ),
        // Tours sans limite seulement : un ancien back garde 72 h et 5 tours,
        // l'échéance de 7 jours y serait fausse.
        if (n.status == 'NEGOTIATING' && !n.roundsLimited)
          Text(
            l.shoppingThreadExpiry,
            key: const Key('nego-shopping-expiry'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: tt.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Capture du panier d'une ancienne demande sans liste d'articles.
class _CartCapture extends StatelessWidget {
  const _CartCapture(this.url);

  final String url;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      button: true,
      label: context.l10n.shoppingRequestCartPhoto,
      excludeSemantics: true,
      child: DonyPressable(
        key: const Key('shopping-request-cart-capture'),
        onTap: () => RequestPhotoViewer.show(context, urls: [url]),
        child: DonyImage(
          url: url,
          width: 64,
          height: 64,
          borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
        ),
      ),
    ),
  );
}

class _ParcelLink extends StatelessWidget {
  const _ParcelLink(this.negotiation);

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return InkWell(
      key: const Key('shopping-request-parcel-link'),
      onTap: () => unawaited(context.push<void>('/bids/${negotiation.bidId}')),
      child: Container(
        constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: Row(
          children: [
            DonyIcon('package', size: 18, color: cs.primary),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Text(
                negotiation.isTravelerView
                    ? l.negotiationThreadSeeParcelButton
                    : l.shoppingAddressSeeParcel,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: cs.primary),
              ),
            ),
            DonyIcon('chevron-right', size: 18, color: cs.primary),
          ],
        ),
      ),
    );
  }
}
