import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_weight_estimate.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Texte agrandi : un prix ou un lien passe sous le texte au lieu de l'écraser
/// à droite.
bool _stacked(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// Lien court à droite d'une ligne (« Modifier », « Proposer un prix »).
class ReserveLink extends StatelessWidget {
  const ReserveLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
      alignment: AlignmentDirectional.centerEnd,
      foregroundColor: Theme.of(context).colorScheme.primary,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: Text(label, maxLines: 1, softWrap: false),
  );
}

/// Précision courte sous un champ ou un prix, avec son icône.
class ReserveHint extends StatelessWidget {
  const ReserveHint({super.key, required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
      child: Row(
        children: [
          DonyIcon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un choix de « Réserver » (la personne, le moyen) : icône, titre, précision,
/// rond.
class ReserveChoiceTile extends StatelessWidget {
  const ReserveChoiceTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sub = subtitle;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          side: BorderSide(
            color: selected ? cs.primary : cs.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.sm,
              ),
              child: Row(
                children: [
                  DonyIcon(
                    icon,
                    size: 22,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (sub != null)
                          Text(
                            sub,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontFeatures: _tabular,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  _RadioDot(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: DonyDuration.micro,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? cs.primary : cs.onSurfaceVariant,
          width: selected ? 7 : 2,
        ),
      ),
    );
  }
}

/// « Ma liste chez Zara » : les articles qui partiront, et « Modifier » quand
/// la liste est celle du téléphone. Sous [DonyReplayMask].
class ReserveListCard extends StatelessWidget {
  const ReserveListCard({super.key, required this.state, this.onEdit});

  final ShoppingReserveState state;

  /// Nul pour les articles d'un colis refusé, qui ne se modifient pas.
  final VoidCallback? onEdit;

  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final edit = onEdit;
    final items = state.items;
    final shown = edit != null && items.length > _shown ? _shown : items.length;
    return BidFormCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: DonyReplayMask(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
              child: Row(
                children: [
                  ShoppingMerchantLogo(
                    code: state.draft.merchantCode,
                    size: 36,
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.shoppingReserveList(reserveMerchant(l, state)),
                        style: tt.titleLarge,
                      ),
                    ),
                  ),
                  if (edit != null) ...[
                    const SizedBox(width: DonySpacing.sm),
                    ReserveLink(
                      key: const Key('shopping-reserve-edit-list'),
                      label: l.commonEdit,
                      onTap: edit,
                    ),
                  ],
                ],
              ),
            ),
            if (items.isEmpty)
              DonyStatusBanner(
                key: const Key('shopping-reserve-no-items'),
                type: DonyStatusBannerType.warning,
                message: l.shoppingProposalNoItems,
              )
            else
              for (final item in items.take(shown)) _ItemRow(item: item),
            if (items.length > shown)
              ShoppingMoreItemsLink(
                buttonKey: const Key('shopping-reserve-more'),
                count: items.length - shown,
                onTap: edit!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Un article : image, nom, précisions, et son prix à droite, avec le même
/// dans la devise du lecteur.
class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final ShoppingSelectionItem item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final muted = tt.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontFeatures: _tabular,
    );
    final amount = item.priceAmount;
    final currency = item.priceCurrency;
    final extras = shoppingItemExtrasLabel(
      l,
      quantity: item.quantity,
      options: item.options,
    );
    final stacked = _stacked(context);
    final price = amount == null || currency == null
        ? Text(l.shoppingSelectionNoPrice, style: muted)
        : Column(
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                shoppingFormatPrice(amount, currency),
                style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: _tabular,
                ),
              ),
              if (reserveReaderPrice(amount, currency) case final String price)
                Text(l.shoppingReserveApprox(price), style: muted),
            ],
          );
    return Padding(
      key: Key('shopping-reserve-item-${item.localId}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ShoppingLocalThumbnail(path: item.localImagePath, size: 44),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium?.copyWith(height: 1.3),
                ),
                if (extras != null)
                  Text(
                    extras,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                if (stacked) price,
              ],
            ),
          ),
          if (!stacked) ...[const SizedBox(width: DonySpacing.sm), price],
        ],
      ),
    );
  }
}

/// « Poids estimé », avec moins et plus.
class ReserveWeightCard extends StatelessWidget {
  const ReserveWeightCard({
    super.key,
    required this.state,
    required this.onWeight,
  });

  final ShoppingReserveState state;
  final ValueChanged<double> onWeight;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final kg = state.weightKg;
    const step = kShoppingWeightStepKg;
    return BidFormCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.shoppingProposalWeightLabel,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                DonyReplayMask(
                  enabled: state.tooHeavy,
                  child: Text(
                    state.tooHeavy
                        ? l.shoppingReserveWeightMax(
                            reserveTravelerStart(l, state.trip),
                            formatWeightKg(l, state.maxKg),
                          )
                        : (state.weightByHand
                              ? l.shoppingReserveWeightByHand
                              : l.shoppingReserveWeightAuto),
                    key: const Key('shopping-reserve-weight-hint'),
                    style: tt.bodySmall?.copyWith(
                      color: state.tooHeavy ? cs.warning : cs.onSurfaceVariant,
                      fontWeight: state.tooHeavy ? FontWeight.w700 : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          RoundStepButton(
            key: const Key('bid-weight-decrement'),
            iconAsset: 'minus',
            semanticLabel: l.bidWizardWeightLess,
            filled: false,
            size: kDonyMinTapTarget,
            onPressed: kg > step ? () => onWeight(kg - step) : null,
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 68),
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
            child: Text(
              formatWeightKg(l, kg),
              key: const Key('bid-weight-value'),
              textAlign: TextAlign.center,
              maxLines: 1,
              style: tt.titleLarge?.copyWith(fontFeatures: _tabular),
            ),
          ),
          RoundStepButton(
            key: const Key('bid-weight-increment'),
            iconAsset: 'plus',
            semanticLabel: l.bidWizardWeightMore,
            filled: true,
            size: kDonyMinTapTarget,
            onPressed: kg + step <= state.maxKg
                ? () => onWeight(kg + step)
                : null,
          ),
        ],
      ),
    );
  }
}

/// Prix du transport pour ce poids, frais compris, et « Proposer un prix ».
class ReservePriceCard extends StatelessWidget {
  const ReservePriceCard({
    super.key,
    required this.state,
    required this.onOffer,
  });

  final ShoppingReserveState state;
  final VoidCallback onOffer;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final muted = tt.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontFeatures: _tabular,
    );
    final code = state.trip.currency;
    final price = state.transport;
    final asked = state.askedPrice;
    final reader = price == null ? null : reserveReaderPrice(price, code);
    final amounts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (price != null)
          Text(
            formatPriceIn(price, code),
            key: const Key('shopping-reserve-price'),
            style: tt.displayMedium?.copyWith(fontFeatures: _tabular),
          ),
        if (reader != null)
          Text(
            l.shoppingReserveAbout(reader),
            key: const Key('shopping-reserve-reader-price'),
            style: muted,
          ),
        if (state.offeredPrice != null && asked != null)
          Text(
            l.shoppingReserveOffered(formatPriceIn(asked, code)),
            key: const Key('shopping-reserve-offered'),
            style: muted,
          ),
      ],
    );
    final offer = ReserveLink(
      key: const Key('shopping-reserve-offer-price'),
      label: l.shoppingReserveOffer,
      onTap: onOffer,
    );
    return BidFormCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.shoppingReserveTransportFor(formatWeightKg(l, state.weightKg)),
            style: muted,
          ),
          if (_stacked(context)) ...[
            amounts,
            offer,
          ] else
            Row(
              children: [
                Expanded(child: amounts),
                const SizedBox(width: DonySpacing.sm),
                offer,
              ],
            ),
        ],
      ),
    );
  }
}

/// Relecture : le colis, la personne, le moyen. Toucher une ligne rouvre son
/// étape ; celle qui manque de quelque chose est en orange.
class ReserveReviewCard extends StatelessWidget {
  const ReserveReviewCard({
    super.key,
    required this.state,
    required this.onCorrect,
  });

  final ShoppingReserveState state;
  final ValueChanged<ShoppingReserveStep> onCorrect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final recipient = state.recipient;
    final line = Divider(
      height: 1,
      indent: DonySpacing.base,
      endIndent: DonySpacing.base,
      color: cs.outlineVariant,
    );
    return BidFormCard(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReviewRow(
              key: const Key('shopping-reserve-review-parcel'),
              icon: 'shopping-bag',
              title: l.shoppingReserveReviewParcel,
              valueKey: const Key('shopping-reserve-parcel'),
              value: [
                reserveMerchant(l, state),
                l.shoppingSelectionItems(state.items.length),
                formatWeightKg(l, state.weightKg),
              ].join(', '),
              missing: state.items.isEmpty,
              onTap: () => onCorrect(ShoppingReserveStep.parcel),
            ),
            line,
            _ReviewRow(
              key: const Key('shopping-reserve-review-recipient'),
              icon: 'user',
              title: l.shoppingReserveRecipient(state.trip.arrivalCity),
              valueKey: const Key('shopping-reserve-recipient'),
              value: switch (recipient) {
                null => l.shoppingReserveNobody,
                final r when r.isMe => l.shoppingReserveMe(r.label),
                final r => r.label,
              },
              missing: recipient == null,
              onTap: () => onCorrect(ShoppingReserveStep.recipient),
            ),
            line,
            _ReviewRow(
              key: const Key('shopping-reserve-review-method'),
              icon: reserveMethodIcon(state.method),
              title: l.shoppingReserveTransport,
              valueKey: const Key('shopping-reserve-method'),
              value: reserveMethodLine(l, state.method),
              missing: state.method == null,
              onTap: () => onCorrect(ShoppingReserveStep.method),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.valueKey,
    required this.missing,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String value;
  final Key valueKey;
  final bool missing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      hint: context.l10n.commonEdit,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.sm,
          ),
          child: Row(
            children: [
              DonyIcon(icon, size: 20, color: cs.primary),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    DonyReplayMask(
                      child: Text(
                        value,
                        key: valueKey,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                          color: missing ? cs.warning : cs.onSurface,
                          fontFeatures: _tabular,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              DonyIcon('pencil', size: 16, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Articles payés à la boutique, transport, et leur total dans la devise du
/// trajet. Un article sans prix : le total laisse la place à la raison.
class ReserveTotalCard extends StatelessWidget {
  const ReserveTotalCard({super.key, required this.state});

  final ShoppingReserveState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final muted = tt.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontFeatures: _tabular,
    );
    final code = state.trip.currency;
    final transport = state.transport;
    final total = state.total;
    String approx(double amount) {
      final price = formatPriceIn(amount, code);
      return state.totalApproximate ? l.shoppingReserveApprox(price) : price;
    }

    final reader = switch (total ?? transport) {
      final double amount => reserveReaderPrice(amount, code),
      null => null,
    };
    return BidFormCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          switch (state.itemsTotal) {
            ShoppingItemsPriced(:final amount) => _Amount(
              label: l.shoppingReserveItemsTotal(reserveMerchant(l, state)),
              amount: approx(amount),
              amountKey: const Key('shopping-reserve-items-total'),
              masked: true,
            ),
            ShoppingItemsUnpriced(:final missing) => Text(
              l.shoppingReserveUnpriced(missing),
              key: const Key('shopping-reserve-unpriced'),
              style: muted,
            ),
          },
          if (transport != null) ...[
            const SizedBox(height: DonySpacing.sm),
            _Amount(
              label: l.shoppingReserveTransport,
              amount: formatPriceIn(transport, code),
              amountKey: const Key('shopping-reserve-transport'),
            ),
          ],
          if (total != null) ...[
            const SizedBox(height: DonySpacing.sm),
            Divider(height: 1, color: cs.outlineVariant),
            const SizedBox(height: DonySpacing.sm),
            _Amount(
              label: l.shoppingReserveTotal,
              amount: approx(total),
              amountKey: const Key('shopping-reserve-total'),
              strong: true,
              masked: true,
            ),
          ],
          if (reader != null)
            DonyReplayMask(
              child: Text(
                l.shoppingReserveAbout(reader),
                key: const Key('shopping-reserve-reader-total'),
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.amount,
    required this.amountKey,
    this.strong = false,
    this.masked = false,
  });

  final String label;
  final String amount;
  final Key amountKey;
  final bool strong;

  /// Prix des articles : jamais dans le replay.
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final style = strong
        ? tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)
        : tt.bodyMedium;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: DonySpacing.sm),
        DonyReplayMask(
          enabled: masked,
          child: Text(
            amount,
            key: amountKey,
            style: style?.copyWith(
              fontWeight: strong ? null : FontWeight.w700,
              fontFeatures: _tabular,
            ),
          ),
        ),
      ],
    );
  }
}

/// Espèces : combien préparer, qui les remet et où.
class ReserveCashNote extends StatelessWidget {
  const ReserveCashNote({super.key, required this.state});

  final ShoppingReserveState state;

  /// Le transport se paie en espèces, à un prix connu.
  static bool shownFor(ShoppingReserveState state) =>
      state.method == BidPaymentMethod.cash && state.transport != null;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final price = state.transport!;
    final code = state.trip.currency;
    final original = formatPriceIn(price, code);
    final reader = reserveReaderPrice(price, code);
    final amount = reader == null
        ? original
        : '$original, ${l.shoppingReserveAbout(reader)}';
    final city = state.trip.arrivalCity;
    return DonyStatusBanner(
      key: const Key('shopping-reserve-cash-note'),
      type: DonyStatusBannerType.warning,
      iconAsset: 'banknote',
      message: state.recipient?.isMe ?? false
          ? l.shoppingReserveCashMe(amount, city)
          : l.shoppingReserveCashOther(amount, city),
    );
  }
}
