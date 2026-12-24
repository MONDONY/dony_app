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
import 'package:dony/features/shopping/domain/shopping_weight_estimate.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Lien court à droite d'une ligne (« Changer », « Modifier »).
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

/// « Paris vers Abidjan, départ mar. 5 janv. », sous les étapes.
class ReserveTripStrip extends StatelessWidget {
  const ReserveTripStrip({super.key, required this.state});

  final ShoppingReserveState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final trip = state.trip;
    return ColoredBox(
      key: const Key('shopping-reserve-trip'),
      color: cs.infoLight,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: DonyLayout.hPadding(context),
          vertical: DonySpacing.sm,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: DonyIcon('plane', size: 16, color: cs.primary),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Text(
                l.shoppingReserveTrip(
                  trip.departureCity,
                  trip.arrivalCity,
                  shoppingDayLabel(l, trip.departureDate),
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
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
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.base,
        DonySpacing.md,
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
                    size: 28,
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.shoppingReserveList(reserveMerchant(l, state)),
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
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
              for (final item in items.take(shown))
                ShoppingItemRow(item: item, keyPrefix: 'shopping-reserve'),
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

/// Poids, personne qui récupère le colis, moyen de paiement : trois lignes
/// déjà remplies, chacune modifiable.
class ReserveDetailsCard extends StatelessWidget {
  const ReserveDetailsCard({
    super.key,
    required this.state,
    required this.onWeight,
    required this.onRecipient,
    required this.onMethod,
  });

  final ShoppingReserveState state;
  final ValueChanged<double> onWeight;
  final VoidCallback onRecipient;
  final VoidCallback onMethod;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final recipient = state.recipient;
    return BidFormCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.items.isNotEmpty) ...[
            _WeightRow(state: state, onWeight: onWeight),
            Divider(height: 1, color: cs.outlineVariant),
          ],
          _Row(
            title: l.shoppingReserveRecipient(state.trip.arrivalCity),
            valueKey: const Key('shopping-reserve-recipient'),
            value: switch (recipient) {
              null => l.shoppingReserveNobody,
              final r when r.isMe => l.shoppingReserveMe(r.label),
              final r => r.label,
            },
            missing: recipient == null,
            masked: true,
            action: ReserveLink(
              key: const Key('shopping-reserve-change-recipient'),
              label: recipient == null
                  ? l.shoppingReserveSet
                  : l.shoppingReserveChange,
              onTap: onRecipient,
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          _Row(
            title: l.shoppingProposalMethodTitle,
            valueKey: const Key('shopping-reserve-method'),
            value: reserveMethodLine(l, state),
            missing: state.method == null,
            masked: true,
            // Un seul moyen accepté : rien à changer.
            action: state.methods.length < 2
                ? null
                : ReserveLink(
                    key: const Key('shopping-reserve-change-method'),
                    label: l.shoppingReserveChange,
                    onTap: onMethod,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.value,
    required this.valueKey,
    this.missing = false,
    this.masked = false,
    this.action,
  });

  final String title;
  final String value;
  final Key valueKey;
  final bool missing;
  final bool masked;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: DonySpacing.xxs),
                  DonyReplayMask(
                    enabled: masked,
                    child: Text(
                      value,
                      key: valueKey,
                      style: tt.bodySmall?.copyWith(
                        color: missing ? cs.warning : cs.onSurfaceVariant,
                        fontWeight: missing ? FontWeight.w700 : null,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (action case final Widget action) ...[
            const SizedBox(width: DonySpacing.sm),
            action,
          ],
        ],
      ),
    );
  }
}

class _WeightRow extends StatelessWidget {
  const _WeightRow({required this.state, required this.onWeight});

  final ShoppingReserveState state;
  final ValueChanged<double> onWeight;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final kg = state.weightKg;
    const step = kShoppingWeightStepKg;
    return Row(
      children: [
        Expanded(
          child: _Row(
            title: l.shoppingProposalWeightLabel,
            valueKey: const Key('shopping-reserve-weight-hint'),
            value: state.tooHeavy
                ? l.shoppingReserveWeightMax(
                    reserveTravelerStart(l, state.trip),
                    formatWeightKg(l, state.maxKg),
                  )
                : (state.weightByHand
                      ? l.shoppingReserveWeightByHand
                      : l.shoppingReserveWeightAuto),
            missing: state.tooHeavy,
            masked: state.tooHeavy,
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
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 60),
          child: Text(
            formatWeightKg(l, kg),
            key: const Key('bid-weight-value'),
            textAlign: TextAlign.center,
            maxLines: 1,
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: _tabular,
            ),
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
    );
  }
}

/// Articles payés à la boutique, transport, et leur total dans la devise du
/// trajet. Un article sans prix : le total laisse la place à la raison.
class ReserveTotalCard extends StatelessWidget {
  const ReserveTotalCard({
    super.key,
    required this.state,
    required this.onOfferPrice,
  });

  final ShoppingReserveState state;
  final VoidCallback onOfferPrice;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final code = state.trip.currency;
    final transport = state.transport;
    final asked = state.askedPrice;
    final total = state.total;
    String approx(double amount) {
      final price = formatPriceIn(amount, code);
      return state.totalApproximate ? l.shoppingReserveApprox(price) : price;
    }

    final reader = switch ((total, transport)) {
      (final double t, _) => reserveReaderPrice(t, code),
      (_, final double t) => reserveReaderPrice(t, code),
      _ => null,
    };
    return BidFormCard(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.md,
        DonySpacing.base,
        DonySpacing.xs,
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
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          },
          const SizedBox(height: DonySpacing.sm),
          _Amount(
            label: state.method == BidPaymentMethod.cash
                ? l.shoppingReserveTransportCash
                : l.shoppingReserveTransport,
            amount: transport == null ? '' : formatPriceIn(transport, code),
            amountKey: const Key('shopping-reserve-transport'),
          ),
          if (state.offeredPrice != null && asked != null)
            Text(
              l.shoppingReserveOffered(formatPriceIn(asked, code)),
              key: const Key('shopping-reserve-offered'),
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: _tabular,
              ),
            ),
          if (total != null) ...[
            const SizedBox(height: DonySpacing.sm),
            Divider(height: 1, color: cs.outlineVariant),
            const SizedBox(height: DonySpacing.sm),
            _Amount(
              label: l.shoppingReserveTotal,
              amount: approx(total),
              amountKey: const Key('shopping-reserve-total'),
              strong: true,
            ),
          ],
          Row(
            children: [
              Expanded(
                child: reader == null
                    ? const SizedBox.shrink()
                    : Text(
                        l.shoppingReserveAbout(reader),
                        key: const Key('shopping-reserve-reader-total'),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontFeatures: _tabular,
                        ),
                      ),
              ),
              const SizedBox(width: DonySpacing.sm),
              ReserveLink(
                key: const Key('shopping-reserve-offer-price'),
                label: l.shoppingReserveOffer,
                onTap: onOfferPrice,
              ),
            ],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            label,
            style: strong
                ? tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)
                : tt.bodyMedium,
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        DonyReplayMask(
          enabled: masked || strong,
          child: Text(
            amount,
            key: amountKey,
            style: (strong ? tt.headlineSmall : tt.bodyMedium)?.copyWith(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final price = state.transport;
    if (price == null) return const SizedBox.shrink();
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

/// Engagement pris en envoyant la demande, sous 500 € d'articles.
class ReserveCustomsLine extends StatelessWidget {
  const ReserveCustomsLine({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: DonyIcon('info', size: 18, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              context.l10n.shoppingReserveCustomsLine,
              key: const Key('shopping-reserve-customs-line'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
