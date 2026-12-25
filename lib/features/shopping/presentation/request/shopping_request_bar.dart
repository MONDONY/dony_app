import 'package:dony/core/config/shopping_flag.dart'
    show shoppingVisibilityListenable, shoppingVisible;
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/domain/shopping_request_steps.dart';
import 'package:dony/features/shopping/presentation/request/shopping_decision_buttons.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart'
    show shoppingConsentRecording;
import 'package:dony/features/shopping/presentation/shopping_decision_facts.dart';
import 'package:dony/features/shopping/presentation/shopping_entry_gate.dart';
import 'package:dony/features/shopping/presentation/shopping_find_another_button.dart';
import 'package:dony/features/shopping/presentation/shopping_order_reminder_banner.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Gestes de la demande : la logique (paiement, accord de réception,
/// confirmations) vit avec l'écran du fil.
@immutable
class ShoppingRequestGestures {
  const ShoppingRequestGestures({
    required this.onPay,
    required this.onAccept,
    required this.onCounter,
    required this.onReject,
    required this.onCancel,
    required this.commissionBar,
    required this.answerBar,
  });

  final VoidCallback onPay;
  final VoidCallback onAccept;
  final VoidCallback onCounter;
  final VoidCallback onReject;

  /// Fermer la demande quand ce n'est pas au lecteur de répondre.
  final VoidCallback onCancel;

  /// Frais de service d'un accord en espèces, côté voyageur.
  final ChatDealSlot commissionBar;

  /// Accepter ou refuser une demande déjà payée, côté voyageur.
  final WidgetBuilder answerBar;
}

/// Barre de décision d'une demande d'achat, nulle quand il n'y a rien à dire :
/// demande envoyée (les phrases toutes prêtes suffisent), commande passée,
/// colis confirmé ou en route.
///
/// [settling] : le transport vient d'être payé, le back ne l'a pas encore dit.
/// [address] : l'adresse du voyageur, une fois la place réservée ; [onOrdered] :
/// « C'est commandé » de son colis.
ChatDealSlot? shoppingRequestBar({
  required BidNegotiation negotiation,
  required ShoppingRequestStage stage,
  required ShoppingRequestGestures gestures,
  required ValueChanged<BidModel> onOrdered,
  required VoidCallback onRetryAddress,
  bool busy = false,
  bool settling = false,
  ShoppingAddressState? address,
}) {
  final bar = _RequestBar(
    negotiation: negotiation,
    stage: stage,
    gestures: gestures,
    onOrdered: onOrdered,
    onRetryAddress: onRetryAddress,
    busy: busy,
    settling: settling,
    address: address,
  );
  return bar._shows
      ? (context, {required compact}) =>
            DonyReplayMask(child: bar._build(context, compact: compact))
      : null;
}

class _RequestBar {
  const _RequestBar({
    required this.negotiation,
    required this.stage,
    required this.gestures,
    required this.onOrdered,
    required this.onRetryAddress,
    required this.busy,
    required this.settling,
    required this.address,
  });

  final BidNegotiation negotiation;
  final ShoppingRequestStage stage;
  final ShoppingRequestGestures gestures;
  final ValueChanged<BidModel> onOrdered;
  final VoidCallback onRetryAddress;
  final bool busy;
  final bool settling;
  final ShoppingAddressState? address;

  bool get _shows => switch (stage) {
    ShoppingRequestStage.waiting ||
    ShoppingRequestStage.confirmed ||
    ShoppingRequestStage.underway => false,
    ShoppingRequestStage.booked => address is! ShoppingAddressMoved,
    _ => true,
  };

  String _price(double amount) => requestPrice(negotiation, amount);

  Widget _build(BuildContext context, {required bool compact}) {
    final l = context.l10n;
    final n = negotiation;
    return switch (stage) {
      ShoppingRequestStage.overdue => _overdue(l, compact: compact),
      ShoppingRequestStage.counterOffer => _offer(l, compact: compact),
      ShoppingRequestStage.toPay => _pay(l, compact: compact),
      ShoppingRequestStage.cashToConfirm => _Decision(
        compact: compact,
        title: l.shoppingDealConfirmTitle(requestOtherStart(l, n)),
        body: n.isCashOnDelivery
            ? l.shoppingDealCashBody(_price(n.proposedGrossEur))
            : l.shoppingDealConfirmBody,
      ),
      ShoppingRequestStage.paidToConfirm => _Decision(
        compact: compact,
        title: l.shoppingDealConfirmTitle(requestOtherStart(l, n)),
        body: l.shoppingDealConfirmBody,
      ),
      ShoppingRequestStage.booked => _order(l, compact: compact),
      ShoppingRequestStage.toAnswer => _answer(l, compact: compact),
      ShoppingRequestStage.awaitingSender => _Decision(
        compact: compact,
        title: l.shoppingDealSenderAnswers(requestOtherStart(l, n)),
        body: l.shoppingDealWeTellYou,
      ),
      ShoppingRequestStage.awaitingPayment => _Decision(
        compact: compact,
        title: l.shoppingDealSenderPays(requestOtherStart(l, n)),
        body: l.shoppingDealWeTellYou,
      ),
      ShoppingRequestStage.commissionToSettle => gestures.commissionBar(
        context,
        compact: compact,
      ),
      ShoppingRequestStage.paidToAnswer => gestures.answerBar(context),
      ShoppingRequestStage.closed => _closed(l, compact: compact),
      ShoppingRequestStage.ended => _Decision(
        compact: compact,
        title: n.status == 'CANCELLED' || n.status == 'EXPIRED'
            ? l.shoppingDealCancelledTitle
            : l.shoppingRequestExpiredTitle,
        body: l.shoppingDealCancelledBody,
      ),
      ShoppingRequestStage.waiting ||
      ShoppingRequestStage.confirmed ||
      ShoppingRequestStage.underway => const SizedBox.shrink(),
    };
  }

  /// Point d'entrée d'un nouvel achat : absent si le Shopping n'est pas visible
  /// pour ce compte.
  Widget _findAnother() => ShoppingEntryGate(
    child: ShoppingFindAnotherButton(
      parcelId: negotiation.bidId,
      items: negotiation.shoppingItems,
      merchantName: negotiation.shoppingMerchantName,
      flat: true,
    ),
  );

  Widget _overdue(AppLocalizations l, {required bool compact}) =>
      ListenableBuilder(
        listenable: shoppingVisibilityListenable,
        builder: (context, _) => _Decision(
          compact: compact,
          title: l.shoppingRequestOverdueTitle(
            requestOtherStart(l, negotiation),
          ),
          // Shopping fermé pour ce compte : aucun autre voyageur à proposer.
          body: shoppingVisible()
              ? l.shoppingRequestOverdueBody
              : l.shoppingRequestOverdueWaitBody,
          action: shoppingVisible() ? _findAnother() : null,
        ),
      );

  Widget _offer(AppLocalizations l, {required bool compact}) {
    final n = negotiation;
    final items = n.shoppingParcelValueCurrency == n.currency
        ? n.shoppingParcelValue
        : null;
    // Prix d'un article dans une autre devise : la valeur a été convertie.
    final converted = n.shoppingItems.any(
      (i) => i.priceCurrency != null && i.priceCurrency != n.currency,
    );
    final total = items == null ? null : _price(items + n.proposedGrossEur);
    final sum = total == null
        ? l.shoppingRequestOfferBody
        : l.shoppingDealWithItems(
            converted ? l.shoppingReserveApprox(total) : total,
          );
    return _Decision(
      compact: compact,
      title: l.shoppingDealAcceptTitle(_price(n.proposedGrossEur)),
      // Espèces : dit avant d'accepter, le résumé est replié.
      body: n.isCashOnDelivery ? '$sum\n${l.shoppingReserveByCash}' : sum,
      keepTitle: true,
      action: _buttons(l, compact: compact, recording: false),
    );
  }

  Widget _buttons(
    AppLocalizations l, {
    required bool compact,
    required bool recording,
  }) {
    final n = negotiation;
    final blocked = busy || recording;
    VoidCallback? unless(VoidCallback onPressed) => blocked ? null : onPressed;
    return ShoppingDecisionButtons(
      compact: compact,
      decline: ShoppingDecisionButton(
        buttonKey: const Key('nego-reject-btn'),
        label: l.shoppingRequestDecline,
        onPressed: unless(gestures.onReject),
      ),
      // Au plafond de contre-offres, le serveur refuserait : le bouton s'efface
      // au lieu de rester gris.
      other: n.canCounter
          ? ShoppingDecisionButton(
              buttonKey: const Key('nego-counter-btn'),
              label: l.shoppingDealOtherPrice,
              onPressed: unless(gestures.onCounter),
            )
          : null,
      accept: ShoppingDecisionButton(
        buttonKey: const Key('nego-accept-btn'),
        label: l.negotiationThreadAcceptButton,
        loading: recording,
        onPressed: unless(gestures.onAccept),
      ),
    );
  }

  Widget _pay(AppLocalizations l, {required bool compact}) {
    if (settling) {
      return _Decision(
        compact: compact,
        title: l.shoppingDealPaid,
        body: l.shoppingDealAddressSoon,
      );
    }
    final mobileMoney = negotiation.isAwaitingMobileMoneyPayment;
    return _Decision(
      compact: compact,
      title: l.shoppingRequestPayBody,
      body: mobileMoney ? l.shoppingDealPayMobileMoney : l.shoppingDealPayCard,
      action: DonyButton(
        key: const Key('nego-pay-btn'),
        label: l.shoppingRequestPayButton(_price(negotiation.proposedGrossEur)),
        iconAsset: mobileMoney ? 'smartphone' : 'credit-card',
        flat: true,
        onPressed: busy ? null : gestures.onPay,
      ),
    );
  }

  Widget _order(AppLocalizations l, {required bool compact}) {
    final BidModel bid;
    switch (address) {
      case ShoppingAddressReady(bid: final ready):
        bid = ready;
      case ShoppingAddressFailed():
        return _Decision(
          compact: compact,
          title: l.shoppingAddressErrorTitle,
          action: DonyButton(
            key: const Key('shopping-address-retry'),
            label: l.commonRetry,
            variant: DonyButtonVariant.secondary,
            onPressed: onRetryAddress,
          ),
        );
      default:
        return _Decision(
          compact: compact,
          title: l.shoppingRequestDoneTitle,
          body: l.shoppingDealAddressSoon,
        );
    }
    final before = bid.shopping?.orderBefore;
    final late = before != null && shoppingOrderDayPassed(before);
    // Avec un site à ouvrir, « Commander chez Zara » d'abord et « C'est
    // commandé » dessous ; sans site, ce dernier est le seul geste.
    final hasShop = ShoppingOrderReminderBanner.carriesOrderButton(bid);
    final ordered = DonyButton(
      key: const Key('shopping-request-ordered'),
      label: l.shoppingOrderPlaced,
      iconAsset: 'clipboard-check',
      flat: true,
      compact: hasShop,
      variant: hasShop ? DonyButtonVariant.ghost : DonyButtonVariant.primary,
      onPressed: () => onOrdered(bid),
    );
    return _Decision(
      compact: compact,
      title: before == null
          ? l.shoppingDealOrderNow
          : late
          ? l.shoppingAddressOrderLate(shoppingEstimatedDayLabel(l, before))
          : l.shoppingDealOrderBefore(shoppingDayLabel(l, before)),
      titleKey: const Key('shopping-address-order-before'),
      warning: late,
      body: hasShop ? l.shoppingDealAddressFollows : null,
      action: hasShop ? ShoppingSenderFooter(bid: bid, flat: true) : ordered,
      secondary: hasShop ? ordered : null,
    );
  }

  Widget _answer(AppLocalizations l, {required bool compact}) =>
      ValueListenableBuilder<Set<String>>(
        valueListenable: shoppingConsentRecording,
        builder: (context, recording, _) {
          final net = shoppingRequestPrice(negotiation);
          return _Decision(
            compact: compact,
            keepTitle: true,
            title: net == null
                ? l.shoppingDealAwaitsAnswer
                : l.shoppingDealNet(_price(net)),
            body: _arrival(l),
            // Adresse réglée sur le trajet : « Accepter » suffit, et voici à
            // quoi il engage. Sans elle, la feuille d'accord le dit.
            note: const ShoppingDecisionCommitment(),
            action: _buttons(
              l,
              compact: compact,
              recording: recording.contains(negotiation.bidId),
            ),
          );
        },
      );

  /// « Le carton arrive chez vous vers le 31 déc., 5 jours avant votre
  /// départ », nul sans date de livraison.
  String? _arrival(AppLocalizations l) {
    final arrives = negotiation.shoppingExpectedDeliveryDate;
    if (arrives == null) return null;
    final line = l.shoppingDealBoxArrives(
      // « 31 déc. » reste entier en fin de ligne.
      shoppingEstimatedDayLabel(l, arrives).replaceAll(' ', '\u00A0'),
    );
    final departure = negotiation.departureDate;
    final spare = departure == null
        ? 0
        : DateTime.utc(departure.year, departure.month, departure.day)
              .difference(
                DateTime.utc(arrives.year, arrives.month, arrives.day),
              )
              .inDays;
    return spare > 0 ? '$line, ${l.shoppingDecisionMargin(spare)}' : line;
  }

  Widget _closed(AppLocalizations l, {required bool compact}) {
    final n = negotiation;
    final other = requestOtherStart(l, n);
    final closure = shoppingRequestClosureOf(n);
    if (n.isTravelerView) {
      return _Decision(
        compact: compact,
        title: switch (closure) {
          ShoppingRequestClosure.byTraveler => l.shoppingDealYouRefused,
          ShoppingRequestClosure.bySender => l.shoppingDealTheyStopped(other),
          ShoppingRequestClosure.expired => l.shoppingRequestExpiredTitle,
        },
      );
    }
    return _Decision(
      compact: compact,
      title: switch (closure) {
        ShoppingRequestClosure.byTraveler => l.shoppingRequestRefusedTitle(
          other,
        ),
        ShoppingRequestClosure.bySender => l.shoppingRequestCancelledTitle,
        ShoppingRequestClosure.expired => l.shoppingRequestExpiredTitle,
      },
      body: shoppingRequestRefunded(n)
          ? l.shoppingRequestRefundedBody
          : l.shoppingRequestClosedBody,
      action: _findAnother(),
    );
  }
}

/// Ce qui se décide, une précision, et le geste. Clavier ouvert, il ne reste que
/// le geste, avec la question quand elle porte un prix ([keepTitle]) ; en grand
/// texte les boutons s'empilent, le prix se lit alors dans le résumé.
class _Decision extends StatelessWidget {
  const _Decision({
    required this.compact,
    required this.title,
    this.titleKey = const Key('shopping-request-title'),
    this.body,
    this.note,
    this.action,
    this.secondary,
    this.keepTitle = false,
    this.warning = false,
  });

  final bool compact;
  final String title;
  final Key titleKey;
  final String? body;
  final Widget? note;
  final Widget? action;
  final Widget? secondary;
  final bool keepTitle;
  final bool warning;

  /// Agrandissement jusqu'où les trois boutons tiennent sur une ligne à 360 dp.
  static const double _oneLine = 1.15;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final body = this.body;
    final action = this.action;
    final titled =
        !compact ||
        action == null ||
        (keepTitle && MediaQuery.textScalerOf(context).scale(1) <= _oneLine);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titled)
          Semantics(
            liveRegion: true,
            child: Text(
              title,
              key: titleKey,
              maxLines: compact ? 1 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
              style: tt.titleLarge?.copyWith(
                color: warning ? cs.warning : cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        if (!compact && body != null)
          Text(
            body,
            key: const Key('shopping-request-body'),
            style: tt.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.4,
              color: cs.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        if (!compact) ?note,
        if (action != null) ...[
          if (titled) const SizedBox(height: DonySpacing.sm),
          action,
        ],
        if (!compact) ?secondary,
      ],
    );
  }
}
