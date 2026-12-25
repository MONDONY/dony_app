import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show elidesFrenchDe, firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/domain/shopping_request_steps.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart'
    show reserveReaderPrice;
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_item_thumbnail.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Message système écrit par le back quand le transport est réglé : l'adresse
/// du voyageur se pose juste après lui.
const kShoppingSettledMessageId = 'shopping-settled';

const _tabular = [FontFeature.tabularFigures()];

/// Ce que la demande d'achat ajoute au fil de la conversation : la demande et
/// son mot, les prix proposés, l'accord ou le refus, puis l'adresse du
/// voyageur ([parcel], une fois réservé). Le paiement et la commande sont
/// écrits par le back.
List<ChatDealItem> shoppingRequestItems(
  AppLocalizations l,
  BidNegotiation n,
  ShoppingRequestStage stage, {
  BidModel? parcel,
}) => [
  for (final step in shoppingRequestSteps(n)) ...[
    ChatDealItem(
      id: step.id,
      at: step.at,
      builder: (context) => DonyReplayMask(
        child: KeyedSubtree(
          key: Key('nego-bubble-${step.id}'),
          child: _stepView(n, step),
        ),
      ),
    ),
    if (step is ShoppingRequestSent && stage == ShoppingRequestStage.waiting)
      ChatDealItem(
        id: 'pay-nothing',
        builder: (_) => _Pill(
          key: const Key('shopping-request-pay-nothing'),
          icon: 'clock',
          text: l.shoppingDealPayNothing(requestMerchant(l, n)),
        ),
      ),
  ],
  if (parcel != null && ShoppingDeliveryCard.shows(parcel))
    ChatDealItem(
      id: 'address',
      afterMessageId: kShoppingSettledMessageId,
      builder: (_) => ShoppingRequestAddress(bid: parcel),
    ),
];

Widget _stepView(BidNegotiation n, ShoppingRequestStep step) => switch (step) {
  ShoppingRequestSent() => _RequestBubble(negotiation: n, step: step),
  ShoppingPriceOffered() => _OfferBubble(negotiation: n, step: step),
  ShoppingPriceAgreed(:final price) => Builder(
    builder: (context) => _Pill(
      icon: 'circle-check',
      text: price == null
          ? context.l10n.shoppingWaitingCashTitle
          : context.l10n.shoppingRequestStepPriceAgreed(requestPrice(n, price)),
    ),
  ),
  ShoppingRequestStopped() => _StoppedLine(negotiation: n, step: step),
};

/// Place d'une bulle : à droite pour le lecteur, à gauche pour l'autre.
class _Side extends StatelessWidget {
  const _Side({required this.mine, required this.child});

  final bool mine;
  final Widget child;

  static const double _share = 0.8;

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * _share,
        ),
        child: child,
      ),
    ),
  );
}

/// Heure d'une bulle, dans la langue et le fuseau du téléphone.
class _Time extends StatelessWidget {
  const _Time(this.at, {required this.color});

  final DateTime at;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    DateFormat.jm(context.l10n.localeName).format(at.toLocal()),
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: 10,
      color: color,
      fontFeatures: _tabular,
    ),
  );
}

/// La demande : ses articles, le transport au prix du lecteur, le mot du
/// client.
class _RequestBubble extends StatelessWidget {
  const _RequestBubble({required this.negotiation, required this.step});

  final BidNegotiation negotiation;
  final ShoppingRequestSent step;

  static const int _thumbs = 2;
  static const double _thumb = 40;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final n = negotiation;
    final mine = step.mine;
    final ink = mine ? cs.onPrimary : cs.onSurface;
    final soft = mine
        ? cs.onPrimary.withValues(alpha: 0.85)
        : cs.onSurfaceVariant;
    final first = firstNameOf(n.counterpartyName);
    final merchant = requestMerchant(l, n);
    final items = n.shoppingItems;
    final price = step.price;
    final at = step.at;
    return _Side(
      mine: mine,
      child: DonyChatBubbleShell(
        isMe: mine,
        meta: at == null ? null : _Time(at, color: soft),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.md,
            DonySpacing.lg,
            DonySpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mine
                    ? l.shoppingRequestScreenTitle
                    : l.shoppingDealRequestOf(
                        elidesFrenchDe(first) ? 'yes' : 'no',
                        first.isEmpty ? l.shoppingSenderFallbackMid : first,
                      ),
                style: tt.bodySmall?.copyWith(color: soft),
              ),
              const SizedBox(height: DonySpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in items.take(_thumbs)) ...[
                    ShoppingItemThumbnail(item: item, size: _thumb),
                    const SizedBox(width: DonySpacing.xs),
                  ],
                  if (items.isNotEmpty) const SizedBox(width: DonySpacing.xs),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items.isEmpty
                              ? merchant
                              : l.shoppingDealItemsFrom(items.length, merchant),
                          style: tt.titleMedium?.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (price != null)
                          Text(
                            n.isTravelerView
                                ? l.shoppingDealForYou(requestPrice(n, price))
                                : l.shoppingDealTransport(
                                    requestPrice(n, price),
                                  ),
                            style: tt.bodySmall?.copyWith(
                              color: soft,
                              fontFeatures: _tabular,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (step.words case final String words) ...[
                const SizedBox(height: DonySpacing.sm),
                Text(
                  words,
                  key: const Key('shopping-request-words'),
                  style: tt.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Un autre prix : le montant en grand, celui d'avant dessous.
class _OfferBubble extends StatelessWidget {
  const _OfferBubble({required this.negotiation, required this.step});

  final BidNegotiation negotiation;
  final ShoppingPriceOffered step;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final n = negotiation;
    final mine = step.mine;
    final ink = mine ? cs.onPrimary : cs.onSurface;
    final soft = mine
        ? cs.onPrimary.withValues(alpha: 0.85)
        : cs.onSurfaceVariant;
    final price = step.price;
    final previous = step.previous;
    // Le client peut lire le prix dans sa monnaie.
    final reader = price == null || n.isTravelerView
        ? null
        : reserveReaderPrice(price, n.currency);
    final at = step.at;
    final small = tt.bodySmall?.copyWith(color: soft, fontFeatures: _tabular);
    return _Side(
      mine: mine,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.md,
          DonySpacing.lg,
          DonySpacing.sm,
        ),
        decoration: BoxDecoration(
          color: mine ? cs.primary : cs.warningLight,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(DonyRadius.card),
            topRight: const Radius.circular(DonyRadius.card),
            bottomLeft: Radius.circular(mine ? DonyRadius.card : DonyRadius.sm),
            bottomRight: Radius.circular(
              mine ? DonyRadius.sm : DonyRadius.card,
            ),
          ),
          border: mine ? null : Border.all(color: cs.warning, width: 1.5),
        ),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mine
                    ? l.shoppingDealYouOffer
                    : l.shoppingDealTheyOffer(requestOtherStart(l, n)),
                style: small,
              ),
              if (price != null)
                Text(
                  requestPrice(n, price),
                  style: tt.headlineMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                    fontFeatures: _tabular,
                  ),
                ),
              if (previous != null)
                Text(
                  l.shoppingDealInsteadOf(requestPrice(n, previous)),
                  style: small,
                ),
              if (reader != null)
                Text(l.shoppingReserveAbout(reader), style: small),
              if (step.words case final String words) ...[
                const SizedBox(height: DonySpacing.xs),
                Text(words, style: tt.bodyMedium?.copyWith(color: ink)),
              ],
              if (at != null)
                Padding(
                  padding: const EdgeInsets.only(top: DonySpacing.xs),
                  child: _Time(at, color: soft),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoppedLine extends StatelessWidget {
  const _StoppedLine({required this.negotiation, required this.step});

  final BidNegotiation negotiation;
  final ShoppingRequestStopped step;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = negotiation;
    final name = requestOtherStart(l, n);
    final line = switch ((step.mine, n.isTravelerView)) {
      (true, true) => l.shoppingDealYouRefused,
      (true, false) => l.shoppingRequestCancelledTitle,
      (false, true) => l.shoppingDealTheyStopped(name),
      (false, false) => l.shoppingDealTheyRefused(name),
    };
    final words = step.words;
    return _Pill(
      icon: 'circle-x',
      text: words == null ? line : '$line\n${l.shoppingRequestQuote(words)}',
    );
  }
}

/// Ligne d'étape au milieu du fil, comme un message système.
class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.md,
          vertical: DonySpacing.sm,
        ),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(DonyRadius.xl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: DonyIcon(icon, size: 14, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: DonySpacing.sm),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontFeatures: _tabular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// L'adresse du voyageur, arrivée dans le fil : où faire livrer, qui le livreur
/// appelle, « Tout copier ».
class ShoppingRequestAddress extends StatelessWidget {
  const ShoppingRequestAddress({super.key, required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) {
    final address = bid.shopping?.receptionAddress;
    if (address == null) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final first = firstNameOf(bid.travelerName);
    final country = shoppingCountryLabel(l, address);
    String? phone;
    final lines = <String>[];
    for (final line in shoppingCopyLines(address)) {
      switch (line.field) {
        case ShoppingCopyField.phone:
          phone = line.value;
        case ShoppingCopyField.city when country != null:
          lines.add('${line.value}, $country');
        default:
          lines.add(line.value);
      }
    }
    return DonyReplayMask(
      child: _Side(
        mine: false,
        child: DonyChatBubbleShell(
          key: const Key('shopping-request-address'),
          isMe: false,
          child: Padding(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: DonyIcon('house', size: 18, color: cs.primary),
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: Text(
                        l.shoppingDealDeliverTo(
                          first.isEmpty ? l.shoppingTravelerFallbackMid : first,
                        ),
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DonySpacing.sm),
                for (final line in lines) Text(line, style: tt.titleLarge),
                const SizedBox(height: DonySpacing.sm),
                if (phone != null)
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: DonyIcon('phone', size: 16, color: cs.primary),
                      ),
                      const SizedBox(width: DonySpacing.sm),
                      Expanded(
                        child: Text(
                          l.shoppingDealForDriver(phone),
                          style: tt.bodyMedium?.copyWith(
                            fontFeatures: _tabular,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  ShoppingTravelerPhone(bid: bid),
                const SizedBox(height: DonySpacing.md),
                DonyButton(
                  key: const Key('shopping-copy-all'),
                  label: l.shoppingCopyAll,
                  iconAsset: 'copy',
                  variant: DonyButtonVariant.secondary,
                  compact: true,
                  onPressed: () => copyShoppingAddress(context, bid),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
