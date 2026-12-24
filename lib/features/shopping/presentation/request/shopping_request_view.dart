import 'package:dony/core/config/shopping_flag.dart' show shoppingVisible;
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart'
    show reserveReaderPrice;
import 'package:dony/features/shopping/presentation/shopping_cash_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Prénom du voyageur en début de phrase, « Le voyageur » sans prénom.
String requestTravelerStart(AppLocalizations l, BidNegotiation n) {
  final first = firstNameOf(n.counterpartyName);
  return first.isEmpty ? l.shoppingTravelerFallback : first;
}

/// Prénom du voyageur en milieu de phrase, « le voyageur » sans prénom.
String requestTravelerMid(AppLocalizations l, BidNegotiation n) {
  final first = firstNameOf(n.counterpartyName);
  return first.isEmpty ? l.shoppingTravelerFallbackMid : first;
}

/// Boutique de la demande en milieu de phrase.
String requestMerchant(AppLocalizations l, BidNegotiation n) {
  final name = n.shoppingMerchantName?.trim() ?? '';
  return name.isEmpty ? l.shoppingReserveShop : name;
}

/// « Votre demande » : ce qui se passe maintenant et ce qui suit, selon le
/// moment ([ShoppingRequestStage]). [details] (articles, prix échangés) vient
/// dessous. Les gestes vivent dans le bas fixe (`ShoppingRequestActions`).
class ShoppingRequestView extends StatelessWidget {
  const ShoppingRequestView({
    super.key,
    required this.negotiation,
    required this.stage,
    required this.details,
    required this.now,
  });

  final BidNegotiation negotiation;
  final ShoppingRequestStage stage;
  final Widget details;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Column(
    key: Key('shopping-request-${stage.name}'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DonySpacing.md,
    children: [
      _hero(context),
      ..._content(context),
      const SizedBox(height: DonySpacing.xs),
      details,
    ],
  );

  Widget _hero(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final n = negotiation;
    final start = requestTravelerStart(l, n);
    final merchant = requestMerchant(l, n);
    final avatar = DonyAvatar(
      name: n.counterpartyName ?? start,
      size: DonyAvatarSize.xl,
      gpPro: n.counterpartyGpPro,
    );
    final words = shoppingTravelerWords(n);
    final quote = words == null ? null : l.shoppingRequestQuote(words);
    return switch (stage) {
      ShoppingRequestStage.waiting => _Hero(
        lead: avatar,
        title: l.shoppingRequestWaitingTitle(start),
        body: l.shoppingRequestWaitingBody(merchant),
      ),
      ShoppingRequestStage.overdue => _Hero(
        lead: _Round(icon: 'clock', color: cs.warning, fill: cs.warningLight),
        title: l.shoppingRequestOverdueTitle(start),
        // Shopping fermé pour ce compte : aucun autre voyageur à proposer.
        body: shoppingVisible()
            ? l.shoppingRequestOverdueBody
            : l.shoppingRequestOverdueWaitBody,
      ),
      ShoppingRequestStage.counterOffer => _Hero(
        lead: avatar,
        title: l.shoppingRequestOfferTitle(start, _price(n.proposedGrossEur)),
        body: quote ?? l.shoppingRequestOfferBody,
      ),
      ShoppingRequestStage.closed => _Hero(
        lead: avatar,
        title: switch (shoppingRequestClosureOf(n)) {
          ShoppingRequestClosure.byTraveler => l.shoppingRequestRefusedTitle(
            start,
          ),
          ShoppingRequestClosure.bySender => l.shoppingRequestCancelledTitle,
          ShoppingRequestClosure.expired => l.shoppingRequestExpiredTitle,
        },
        body: shoppingRequestRefunded(n)
            ? l.shoppingRequestRefundedBody
            : l.shoppingRequestClosedBody,
      ),
      ShoppingRequestStage.toPay => _Hero(
        lead: avatar,
        title: l.shoppingRequestPayTitle(start),
        body: l.shoppingRequestPayBody,
      ),
      ShoppingRequestStage.cashToConfirm => _Hero(
        lead: avatar,
        title: l.shoppingRequestAgreedTitle(start),
        body: l.shoppingRequestAgreedBody(merchant),
      ),
      ShoppingRequestStage.paidToConfirm => _Hero(
        lead: avatar,
        title: l.shoppingRequestPaidTitle,
        body: l.shoppingRequestAgreedBody(merchant),
      ),
      ShoppingRequestStage.booked => _Hero(
        lead: _Round(
          icon: 'circle-check',
          color: cs.success,
          fill: cs.successLight,
        ),
        title: l.shoppingRequestDoneTitle,
        body: l.shoppingRequestDoneBody(requestTravelerMid(l, n)),
      ),
    };
  }

  String _price(double amount) => formatPriceIn(amount, negotiation.currency);

  List<Widget> _content(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final n = negotiation;
    switch (stage) {
      case ShoppingRequestStage.waiting:
        final due = _dueLabel(l);
        return [
          _NextSteps(negotiation: n),
          if (due != null)
            _Note(
              key: const Key('shopping-request-reply-due'),
              icon: 'clock',
              text: due,
              color: cs.warning,
              fill: cs.warningLight,
            ),
          if (ShoppingCashNotice.shows(n)) ShoppingCashNotice(negotiation: n),
        ];
      case ShoppingRequestStage.counterOffer:
        return [
          _OfferCard(negotiation: n),
          if (ShoppingCashNotice.shows(n)) ShoppingCashNotice(negotiation: n),
        ];
      case ShoppingRequestStage.toPay:
        return [_PayCard(negotiation: n), _PayMethod(negotiation: n)];
      case ShoppingRequestStage.cashToConfirm ||
          ShoppingRequestStage.paidToConfirm:
        final paid = stage == ShoppingRequestStage.paidToConfirm;
        final price = _price(n.proposedGrossEur);
        return [
          _Steps(
            steps: [
              (
                lead: _StepIcon(
                  'check',
                  color: cs.success,
                  fill: cs.successLight,
                ),
                title: paid
                    ? l.shoppingRequestStepPaid(price)
                    : l.shoppingRequestStepPriceAgreed(price),
                hint: paid
                    ? l.shoppingRequestStepPaidHint
                    : l.shoppingReserveByCash,
              ),
              (
                lead: const _StepIcon('hourglass'),
                title: l.shoppingRequestStepConfirm(requestTravelerStart(l, n)),
                hint: l.shoppingRequestStepConfirmHint,
              ),
              (
                lead: const _StepIcon('map-pin'),
                title: l.shoppingRequestStepAddressHere,
                hint: l.shoppingRequestStepAddressHereHint,
              ),
            ],
          ),
          if (ShoppingCashNotice.shows(n)) ShoppingCashNotice(negotiation: n),
        ];
      case ShoppingRequestStage.overdue ||
          ShoppingRequestStage.closed ||
          ShoppingRequestStage.booked:
        return const [];
    }
  }

  /// « Sans accord demain à 18:05, … », nul une fois que le voyageur a
  /// répondu, ou sans l'heure du back.
  String? _dueLabel(AppLocalizations l) {
    final due = negotiation.shoppingReplyDueAt?.toLocal();
    if (due == null) return null;
    final today = now.toLocal();
    final days = DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    return l.shoppingRequestReplyDue(
      switch (days) {
        0 => 'today',
        1 => 'tomorrow',
        _ => 'other',
      },
      DateFormat.jm(l.localeName).format(due),
      shoppingEstimatedDayLabel(l, due),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.lead, required this.title, required this.body});

  final Widget lead;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.sm,
      ),
      // Prénom et mots du voyageur.
      child: DonyReplayMask(
        child: Column(
          children: [
            ExcludeSemantics(child: lead),
            const SizedBox(height: DonySpacing.md),
            Semantics(
              header: true,
              child: Text(
                title,
                key: const Key('shopping-request-title'),
                textAlign: TextAlign.center,
                style: tt.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  fontFeatures: _tabular,
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              body,
              key: const Key('shopping-request-body'),
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.color, required this.fill});

  final String icon;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    width: 72,
    height: 72,
    decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
    child: Center(child: DonyIcon(icon, size: 32, color: color)),
  );
}

typedef _Step = ({Widget lead, String title, String hint});

class _StepIcon extends StatelessWidget {
  const _StepIcon(this.icon, {this.color, this.fill});

  final String icon;
  final Color? color;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: fill ?? cs.infoLight,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: DonyIcon(icon, size: 18, color: color ?? cs.primary),
      ),
    );
  }
}

/// Étapes numérotées par leur ordre : une icône, ce qui se passe, une
/// précision.
class _Steps extends StatelessWidget {
  const _Steps({required this.steps, this.title});

  final List<_Step> steps;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BidFormCard(
      key: const Key('shopping-request-steps'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: DonyReplayMask(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.md,
          children: [
            if (title case final String title)
              Text(
                title,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            for (final step in steps)
              Row(
                children: [
                  ExcludeSemantics(child: step.lead),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: _tabular,
                          ),
                        ),
                        Text(
                          step.hint,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontFeatures: _tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// En attente : ce qui suivra l'accord. En espèces, rien ne se paie dans
/// l'app, le voyageur confirme.
class _NextSteps extends StatelessWidget {
  const _NextSteps({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = negotiation;
    final merchant = requestMerchant(l, n);
    final orderBefore = n.shoppingOrderBefore;
    return _Steps(
      title: l.shoppingRequestNextTitle(requestTravelerMid(l, n)),
      steps: [
        if (n.isCashOnDelivery)
          (
            lead: const _StepIcon('hourglass'),
            title: l.shoppingRequestStepConfirm(requestTravelerStart(l, n)),
            hint: l.shoppingRequestStepConfirmHint,
          )
        else
          (
            lead: const _StepIcon('credit-card'),
            title: l.shoppingRequestStepPay,
            hint: l.shoppingRequestStepPayHint(
              formatPriceIn(n.proposedGrossEur, n.currency),
            ),
          ),
        (
          lead: const _StepIcon('map-pin'),
          title: l.shoppingRequestStepAddress,
          hint: l.shoppingRequestStepAddressHint(requestTravelerMid(l, n)),
        ),
        (
          lead: ShoppingMerchantLogo(
            code: n.shoppingItems.firstOrNull?.merchantCode,
          ),
          title: l.shoppingRequestStepOrder(merchant),
          hint: orderBefore == null
              ? l.shoppingRequestStepAddressHereHint
              : l.shoppingRequestStepOrderHint(
                  shoppingEstimatedDayLabel(l, orderBefore),
                ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    required this.fill,
  });

  final String icon;
  final String text;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(DonyRadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: DonyIcon(icon, size: 18, color: color)),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: DonyReplayMask(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  height: 1.45,
                  fontFeatures: _tabular,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.amount,
    this.amountKey,
    this.strong = false,
  });

  final String label;
  final String amount;
  final Key? amountKey;
  final bool strong;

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
        Text(
          amount,
          key: amountKey,
          style: (strong ? tt.titleLarge : tt.bodyMedium)?.copyWith(
            fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
            fontFeatures: _tabular,
          ),
        ),
      ],
    );
  }
}

/// Autre prix du voyageur, en face de celui du client.
class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.negotiation});

  final BidNegotiation negotiation;

  /// Dernier prix proposé par le client.
  double? get _mine {
    final messages = negotiation.messages;
    String? sender;
    double? price;
    for (final m in messages) {
      if (m.kind == BidNegotiationMessageKind.proposal) sender ??= m.authorId;
      if (m.authorId == sender && m.proposedGrossEur != null) {
        price = m.proposedGrossEur;
      }
    }
    return price;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final n = negotiation;
    String price(double amount) => formatPriceIn(amount, n.currency);
    final mine = _mine;
    final items = n.shoppingParcelValueCurrency == n.currency
        ? n.shoppingParcelValue
        : null;
    // Prix d'un article dans une autre devise : la valeur a été convertie.
    final converted = n.shoppingItems.any(
      (i) => i.priceCurrency != null && i.priceCurrency != n.currency,
    );
    final reader = reserveReaderPrice(n.proposedGrossEur, n.currency);
    return BidFormCard(
      key: const Key('shopping-request-offer'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: DonyReplayMask(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.sm,
          children: [
            if (mine != null)
              _Line(
                label: l.shoppingRequestOfferMine,
                amount: price(mine),
                amountKey: const Key('shopping-request-mine'),
              ),
            _Line(
              label: l.shoppingRequestOfferTheirs,
              amount: price(n.proposedGrossEur),
              amountKey: const Key('shopping-request-theirs'),
              strong: true,
            ),
            if (reader != null)
              Text(
                l.shoppingReserveAbout(reader),
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontFeatures: _tabular,
                ),
              ),
            if (items != null) ...[
              Divider(height: 1, color: cs.outlineVariant),
              _Line(
                label: l.shoppingRequestOfferWithItems,
                amount: converted
                    ? l.shoppingReserveApprox(price(items + n.proposedGrossEur))
                    : price(items + n.proposedGrossEur),
                amountKey: const Key('shopping-request-with-items'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Transport à payer : la part du voyageur, les frais de service, le total.
class _PayCard extends StatelessWidget {
  const _PayCard({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final n = negotiation;
    final gross = n.proposedGrossEur;
    final fee = n.commissionEur;
    final weight = n.weightKg;
    final reader = reserveReaderPrice(gross, n.currency);
    return BidFormCard(
      key: const Key('shopping-request-pay'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DonySpacing.sm,
        children: [
          // Sans le détail du back, le total suffit : l'app ne recalcule pas.
          if (fee != null) ...[
            _Line(
              label: weight == null
                  ? l.shoppingRequestPayPrice
                  : l.shoppingRequestPayPriceFor(formatWeightKg(l, weight)),
              amount: formatPriceIn(gross - fee, n.currency),
              amountKey: const Key('shopping-request-net'),
            ),
            _Line(
              label: l.shoppingRequestPayFee,
              amount: formatPriceIn(fee, n.currency),
              amountKey: const Key('shopping-request-fee'),
            ),
            Divider(height: 1, color: cs.outlineVariant),
          ],
          _Line(
            label: l.shoppingRequestPayTotal,
            amount: formatPriceIn(gross, n.currency),
            amountKey: const Key('shopping-request-total'),
            strong: true,
          ),
          if (reader != null)
            Text(
              l.shoppingReserveAbout(reader),
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: _tabular,
              ),
            ),
        ],
      ),
    );
  }
}

/// Moyen déjà choisi, la protection, et le rappel que les articles se paient
/// après.
class _PayMethod extends StatelessWidget {
  const _PayMethod({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final mobileMoney =
        negotiation.paymentMethod == BidPaymentMethod.mobileMoney;
    Widget reassurance(String icon, String text, Color color) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: DonyIcon(icon, size: 20, color: color)),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            text,
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.md,
      children: [
        BidFormCard(
          key: const Key('shopping-request-method'),
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mobileMoney
                          ? l.shoppingRequestPayMobileMoney
                          : l.shoppingRequestPayCard,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l.shoppingRequestPayChosen,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              ExcludeSemantics(
                child: DonyIcon(
                  mobileMoney ? 'smartphone' : 'credit-card',
                  size: 22,
                  color: cs.primary,
                ),
              ),
            ],
          ),
        ),
        reassurance('shield-check', l.shoppingRequestPaySafe, cs.success),
        reassurance(
          'shopping-bag',
          l.shoppingRequestPayItemsLater(requestMerchant(l, negotiation)),
          cs.primary,
        ),
      ],
    );
  }
}
