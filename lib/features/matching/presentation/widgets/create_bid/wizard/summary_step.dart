import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/pricing/pricing_labels.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_fee_scale_notice.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/payments/presentation/widgets/payment_method_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Une tuile du récapitulatif : un libellé court (« Poids »), la valeur
/// saisie (« 5 kg ») et l'écran où la modifier.
@immutable
class SummaryTile {
  const SummaryTile({
    required this.label,
    required this.value,
    required this.step,
  });

  final String label;
  final String value;
  final CreateBidStep step;
}

/// Moyen choisi par défaut : la carte bancaire si le trajet l'accepte, sinon
/// le premier moyen disponible. L'appelant garantit une liste non vide : un
/// trajet propose toujours au moins un moyen de paiement.
BidPaymentMethod defaultSummaryMethod(List<BidPaymentMethod> methods) {
  assert(methods.isNotEmpty, 'defaultSummaryMethod: methods is empty');
  return methods.contains(BidPaymentMethod.stripe)
      ? BidPaymentMethod.stripe
      : methods.first;
}

/// Libellé du bouton du récapitulatif : « Payer {amount} » par carte (le
/// paiement part tout de suite), « Envoyer ma demande » en mobile money et en
/// espèces (rien n'est payé ici), « Envoyer ma proposition » en négociation.
String summaryCtaLabel(
  AppLocalizations l10n,
  BidPaymentMethod m,
  String amount, {
  required bool negotiation,
}) {
  if (negotiation) return l10n.bidCreateSendProposalButton;
  return m == BidPaymentMethod.stripe
      ? l10n.bidWizardPayButton(amount)
      : l10n.bidWizardSendButton;
}

/// Libellé de la ligne de total, selon le moyen choisi.
String summaryTotalLabel(AppLocalizations l10n, BidPaymentMethod m) =>
    switch (m) {
      BidPaymentMethod.cash => l10n.bidWizardTotalCash,
      BidPaymentMethod.mobileMoney => l10n.bidWizardTotalMobileMoney,
      _ => l10n.bidWizardTotalCard,
    };

/// Écran 4 du parcours « Faire une demande » : le récapitulatif en tuiles et
/// le choix du moyen de paiement.
///
/// - Quatre tuiles 2 × 2 ([tiles]) : chacune est un bouton qui ramène à son
///   écran ([onEdit]).
/// - Une grande carte par moyen de [methods] (ordre conservé). La carte
///   choisie est bleue pleine, avec une coche et son explication complète ;
///   les autres sont blanches avec une phrase courte. Si [method] n'est pas
///   dans [methods] (trajet en espèces seules alors que l'écran partait de la
///   carte), le récapitulatif ramène le choix sur [defaultSummaryMethod].
/// - La ligne de total ([totalLabel] + [totalAmount], absente sans montant,
///   en négociation), « Voir le détail » qui déplie [priceDetail], « + Code
///   promo » ([onPromo]), puis les avis ([notices]).
///
/// Le bouton de paiement n'est pas ici : il vit dans [SummaryBottomBar],
/// posée dans la barre du bas du cadre du parcours.
class SummaryStep extends StatefulWidget {
  SummaryStep({
    super.key,
    required this.tiles,
    required this.methods,
    required this.method,
    required this.totalLabel,
    required this.totalAmount,
    required this.priceDetail,
    required this.notices,
    required this.onPromo,
    required this.onEdit,
    this.negotiation = false,
  }) : assert(methods.isNotEmpty, 'SummaryStep: methods is empty');

  final List<SummaryTile> tiles;

  /// Moyens acceptés par le trajet, jamais vide (garanti par l'appelant).
  final List<BidPaymentMethod> methods;

  /// Proposition de prix : rien n'est bloqué avant l'accord du voyageur, la
  /// carte bancaire choisie le dit.
  final bool negotiation;
  final ValueNotifier<BidPaymentMethod> method;

  /// « Total par carte, frais inclus » ([summaryTotalLabel]).
  final String totalLabel;

  /// Total frais inclus, déjà formaté. `null` : pas de ligne de total.
  final String? totalAmount;

  /// Détail du prix (prix du voyageur + frais de service), déplié par « Voir
  /// le détail ».
  final Widget priceDetail;

  /// Avis sous le paiement ([SummaryNotices]).
  final Widget notices;
  final VoidCallback onPromo;
  final void Function(CreateBidStep step) onEdit;

  @override
  State<SummaryStep> createState() => _SummaryStepState();
}

class _SummaryStepState extends State<SummaryStep> {
  /// Détail du prix déplié : pur affichage, propre à cet écran.
  final _detailOpen = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _alignMethod();
  }

  @override
  void didUpdateWidget(SummaryStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.methods, widget.methods)) _alignMethod();
  }

  /// Ramène le choix sur un moyen disponible. Après l'image : écrire dans le
  /// notifier pendant la construction rebâtirait ses auditeurs en plein build.
  void _alignMethod() {
    if (widget.methods.contains(widget.method.value)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!widget.methods.contains(widget.method.value)) {
        widget.method.value = defaultSummaryMethod(widget.methods);
      }
    });
  }

  @override
  void dispose() {
    _detailOpen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.bidWizardSummaryTitle,
          style: tt.headlineLarge?.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.15,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        _TileGrid(tiles: widget.tiles, onEdit: widget.onEdit),
        const SizedBox(height: DonySpacing.lg),
        Text(
          l.bidWizardPayQuestion,
          style: tt.titleLarge?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: DonySpacing.md - 2),
        ValueListenableBuilder<BidPaymentMethod>(
          valueListenable: widget.method,
          builder: (context, value, _) {
            final selected = widget.methods.contains(value)
                ? value
                : defaultSummaryMethod(widget.methods);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, m) in widget.methods.indexed) ...[
                  if (i > 0) const SizedBox(height: DonySpacing.sm),
                  _PaymentChoiceCard(
                    key: Key('summary-pay-${m.name}'),
                    method: m,
                    selected: m == selected,
                    negotiation: widget.negotiation,
                    onTap: () => widget.method.value = m,
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: DonySpacing.base),
        if (widget.totalAmount case final amount?) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  widget.totalLabel,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Text(
                amount,
                key: const Key('summary-total-amount'),
                style: tt.headlineMedium?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.xs),
        ],
        // Wrap : à grande taille de texte, « + Code promo » passe sous
        // « Voir le détail » au lieu de déborder.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              if (widget.totalAmount != null)
                ValueListenableBuilder<bool>(
                  valueListenable: _detailOpen,
                  builder: (context, open, _) => _TextLink(
                    key: const Key('summary-detail-link'),
                    label: l.bidWizardPriceDetail,
                    iconAsset: 'chevron-down',
                    iconTurns: open ? 0.5 : 0,
                    trailingIcon: true,
                    onTap: () => _detailOpen.value = !open,
                  ),
                ),
              _TextLink(
                key: const Key('summary-promo-link'),
                label: l.bidWizardPromoLink,
                onTap: widget.onPromo,
              ),
            ],
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _detailOpen,
          builder: (context, open, _) => AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open && widget.totalAmount != null
                ? Padding(
                    padding: const EdgeInsets.only(top: DonySpacing.sm),
                    child: widget.priceDetail,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        widget.notices,
      ],
    );
  }
}

// ── Tuiles ─────────────────────────────────────────────────────────────────────

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles, required this.onEdit});

  final List<SummaryTile> tiles;
  final void Function(CreateBidStep step) onEdit;

  @override
  Widget build(BuildContext context) {
    const gap = DonySpacing.md - 2;
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: gap));
      rows.add(
        Row(
          children: [
            Expanded(child: _tile(i)),
            const SizedBox(width: gap),
            // Tuile seule sur sa ligne : elle garde sa demi-largeur.
            Expanded(
              child: i + 1 < tiles.length ? _tile(i + 1) : const SizedBox(),
            ),
          ],
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _tile(int i) => _SummaryTileView(
    key: Key('summary-tile-$i'),
    tile: tiles[i],
    onTap: () => onEdit(tiles[i].step),
  );
}

class _SummaryTileView extends StatelessWidget {
  const _SummaryTileView({super.key, required this.tile, required this.onTap});

  final SummaryTile tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: context.l10n.bidWizardEditTile(tile.label),
      value: tile.value,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: cs.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 74,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.md + 2,
                vertical: DonySpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tile.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DonyIcon('pencil', size: 14, color: cs.primary),
                    ],
                  ),
                  Text(
                    tile.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Cartes de paiement ─────────────────────────────────────────────────────────

/// Une carte du choix de paiement. Choisie : fond `cs.primary` plein, texte
/// blanc, coche blanche, explication complète (et les opérateurs en mobile
/// money). Non choisie : blanche, contour 1,5 px, rond vide, phrase courte.
/// Lue comme un bouton radio d'un groupe exclusif.
class _PaymentChoiceCard extends StatelessWidget {
  const _PaymentChoiceCard({
    super.key,
    required this.method,
    required this.selected,
    required this.negotiation,
    required this.onTap,
  });

  final BidPaymentMethod method;
  final bool selected;
  final bool negotiation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (title, icon, short, long) = switch (method) {
      BidPaymentMethod.cash => (
        l.paymentMethodCash,
        'banknote',
        l.bidWizardCashShort,
        l.bidWizardCashLong,
      ),
      BidPaymentMethod.mobileMoney => (
        l.paymentMethodMobileMoney,
        'smartphone',
        l.bidWizardMobileMoneyShort,
        l.bidWizardMobileMoneyLong,
      ),
      _ => (
        l.paymentMethodCard,
        'credit-card',
        l.bidWizardCardShort,
        // Proposition de prix : rien n'est débité ni bloqué avant l'accord.
        negotiation ? l.bidCreateCardModeNegotiationBody : l.bidWizardCardLong,
      ),
    };
    final line = selected ? long : short;
    final onCard = selected ? cs.onPrimary : cs.onSurface;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      container: true,
      label: '$title\n$line',
      onTap: onTap,
      // Titre et phrase sont déjà dans le libellé ; les opérateurs du mobile
      // money restent lisibles, en nœuds enfants de la carte.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.md + 2,
            DonySpacing.md,
            DonySpacing.md + 2,
            DonySpacing.md,
          ),
          decoration: BoxDecoration(
            color: selected ? cs.primary : cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? cs.primary : cs.outline,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.onPrimary.withValues(alpha: 0.16)
                            : cs.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(DonyRadius.md),
                      ),
                      child: DonyIcon(
                        icon,
                        size: 22,
                        color: selected ? cs.onPrimary : cs.primary,
                      ),
                    ),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: tt.titleLarge?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: onCard,
                            ),
                          ),
                          const SizedBox(height: DonySpacing.xxs),
                          Text(
                            line,
                            style: tt.bodySmall?.copyWith(
                              fontSize: 13,
                              height: 1.35,
                              color: selected
                                  ? cs.onPrimary.withValues(alpha: 0.92)
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DonySpacing.md - 2),
                    if (selected)
                      Container(
                        key: const Key('summary-pay-check'),
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: cs.onPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: DonyIcon('check', size: 16, color: cs.primary),
                      )
                    else
                      Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.outline, width: 2),
                        ),
                      ),
                  ],
                ),
              ),
              if (selected && method == BidPaymentMethod.mobileMoney) ...[
                const SizedBox(height: DonySpacing.md - 2),
                const Padding(
                  padding: EdgeInsets.only(left: 44 + DonySpacing.md),
                  child: OperatorChips(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Lien texte d'une ligne, icône et texte sur la même ligne.
class _TextLink extends StatelessWidget {
  const _TextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.iconAsset,
    this.iconTurns = 0,
    this.trailingIcon = false,
  });

  final String label;
  final VoidCallback onTap;
  final String? iconAsset;
  final double iconTurns;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final icon = iconAsset == null
        ? null
        : AnimatedRotation(
            turns: iconTurns,
            duration: const Duration(milliseconds: 200),
            child: DonyIcon(iconAsset!, size: 16, color: cs.primary),
          );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null && !trailingIcon) ...[
                  icon,
                  const SizedBox(width: DonySpacing.xs),
                ],
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: tt.labelLarge?.copyWith(color: cs.primary),
                ),
                if (icon != null && trailingIcon) ...[
                  const SizedBox(width: DonySpacing.xs),
                  icon,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Avis sous le paiement ──────────────────────────────────────────────────────

/// Avis du récapitulatif, en petit sous le choix de paiement : voyageur
/// particulier ([individualTraveler]), contrôle du colis à la remise,
/// avertissement des espèces (espèces seulement) et frais d'annulation
/// (paiement en ligne d'un colis qui se crée ici : ni espèces ni
/// négociation).
class SummaryNotices extends StatelessWidget {
  const SummaryNotices({
    super.key,
    required this.method,
    required this.individualTraveler,
    required this.negotiation,
  });

  final BidPaymentMethod method;
  final bool individualTraveler;
  final bool negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cash = method == BidPaymentMethod.cash;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (individualTraveler) ...[
          _SmallNotice(
            key: const Key('summary-notice-individual'),
            iconAsset: 'info',
            title: l.bidCreateIndividualTravelerTitle,
            message: l.bidCreateIndividualTravelerBody,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        _SmallNotice(
          key: const Key('summary-notice-handover'),
          iconAsset: 'package',
          message: l.bidCreateHandoverCheckNotice,
        ),
        if (cash) ...[
          const SizedBox(height: DonySpacing.sm),
          const CashEscrowWarning(),
        ],
        if (!cash && !negotiation) ...[
          const SizedBox(height: DonySpacing.xs),
          const CancellationFeeScaleNotice(),
        ],
      ],
    );
  }
}

class _SmallNotice extends StatelessWidget {
  const _SmallNotice({
    super.key,
    required this.iconAsset,
    required this.message,
    this.title,
  });

  final String iconAsset;
  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final style = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: DonyIcon(iconAsset, size: 14, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: DonySpacing.xs + 2),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (title case final t?)
                  TextSpan(
                    text: '$t\n',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                TextSpan(text: message),
              ],
            ),
            style: style,
          ),
        ),
      ],
    );
  }
}

// ── Barre du bas ───────────────────────────────────────────────────────────────

/// Barre du bas de l'écran 4, à poser dans le `bottom` de
/// `CreateBidWizardScaffold` : le bouton de paiement en pleine largeur
/// ([ctaLabel], voir [summaryCtaLabel]) et « Précédent » dessous.
/// [submitting] vrai : chargement, bouton inactif (envoi lancé).
class SummaryBottomBar extends StatelessWidget {
  const SummaryBottomBar({
    super.key,
    required this.ctaLabel,
    required this.onPay,
    required this.onPrevious,
    required this.submitting,
  });

  final String ctaLabel;
  final VoidCallback onPay;
  final VoidCallback onPrevious;
  final ValueListenable<bool> submitting;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: submitting,
          builder: (context, busy, _) => DonyButton(
            key: const Key('summary-pay-button'),
            label: ctaLabel,
            isLoading: busy,
            onPressed: busy ? null : onPay,
            // Pas de halo : il déborderait sur le contenu qui défile.
            flat: true,
          ),
        ),
        const SizedBox(height: DonySpacing.xs),
        DonyButton(
          key: const Key('summary-previous-button'),
          label: context.l10n.bidWizardPrevious,
          onPressed: onPrevious,
          variant: DonyButtonVariant.ghost,
        ),
      ],
    );
  }
}

// ── Widgets repris de l'ancien formulaire ─────────────────────────────────────
//
// Déplacés depuis `create_bid_bottom_sheet.dart`, qui les importe tant que son
// étape « Comment payer ? » existe. `PaymentMethodSelector` et les contenus
// de cartes ouvertes (`CardModeContent`, `MobileMoneyModeContent`,
// `CashModeContent`) disparaissent avec elle (tâche 7) : le récapitulatif
// utilise `_PaymentChoiceCard`.

// ── Payment method selector ────────────────────────────────────────────────────

class PaymentMethodSelector extends StatelessWidget {
  const PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onChanged,
    this.isCashAvailable = false,
    this.isStripeAvailable = true,
    this.isMobileMoneyAvailable = false,
    this.total,
    this.currency,
    this.negotiation = false,
  });

  final BidPaymentMethod selectedMethod;
  final ValueChanged<BidPaymentMethod> onChanged;
  final bool isCashAvailable;
  final bool isStripeAvailable;
  final bool isMobileMoneyAvailable;

  /// Montant à afficher dans la carte ouverte. Absent en négociation : le
  /// prix n'y est pas encore connu, la carte n'explique alors que le mode.
  final double? total;
  final String? currency;

  /// Proposition de prix : la carte n'est débitée qu'une fois le prix accepté.
  final bool negotiation;

  @override
  Widget build(BuildContext context) {
    // Du plus immédiat au plus manuel : carte, mobile money, espèces. Les
    // clés vivent sur les en-têtes : tests et accessibilité s'y attachent.
    final l = context.l10n;
    final choices = <DonyChoice<BidPaymentMethod>>[
      if (isStripeAvailable)
        DonyChoice(
          value: BidPaymentMethod.stripe,
          title: l.paymentMethodCard,
          subtitle: l.bidCreateCardModeSubtitle,
          iconAsset: 'credit-card',
          key: const Key('payment-method-stripe'),
          expanded: (context) => CardModeContent(
            total: total,
            currency: currency,
            negotiation: negotiation,
          ),
        ),
      if (isMobileMoneyAvailable)
        DonyChoice(
          value: BidPaymentMethod.mobileMoney,
          title: l.paymentMethodMobileMoney,
          subtitle: l.bidCreateMobileMoneySubtitle,
          iconAsset: 'smartphone',
          key: const Key('payment-method-mobile-money'),
          expanded: (context) =>
              MobileMoneyModeContent(total: total, currency: currency),
        ),
      if (isCashAvailable)
        DonyChoice(
          value: BidPaymentMethod.cash,
          title: l.paymentMethodCash,
          subtitle: l.bidCreateCashModeSubtitle,
          iconAsset: 'banknote',
          key: const Key('payment-method-cash'),
          expanded: (context) =>
              CashModeContent(total: total, currency: currency),
        ),
    ];
    if (choices.isEmpty) return const SizedBox.shrink();
    return DonyExpandableChoice<BidPaymentMethod>(
      choices: choices,
      value: selectedMethod,
      onChanged: onChanged,
    );
  }
}

// ── Cash escrow warning (D5) ────────────────────────────────────────────────────
//
// Contenu informatif uniquement (jamais de DonyButton ici) — reste dans le
// `child` scrollable du picker, jamais dans la barre du bas.
class CashEscrowWarning extends StatelessWidget {
  const CashEscrowWarning({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyIcon('triangle-alert', size: 16, color: cs.warning),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            context.l10n.bidCreateCashEscrowWarning,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ── Contenu des cartes ouvertes ────────────────────────────────────────────────
//
// Du contenu et des champs seulement — jamais de DonyButton ici, le CTA reste
// dans la barre du bas. Le montant n'est rendu que s'il est connu (pas en
// négociation).

class CardModeContent extends StatelessWidget {
  const CardModeContent({
    super.key,
    required this.total,
    required this.currency,
    this.negotiation = false,
  });

  final double? total;
  final String? currency;
  final bool negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateEscrowTag,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          negotiation
              ? context.l10n.bidCreateCardModeNegotiationBody
              : context.l10n.bidCreateCardModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        const PaymentMethodNames(compact: true),
        const SizedBox(height: DonySpacing.md),
        _PanelAssurance(text: context.l10n.bidCreateRefundAssurance),
      ],
    );
  }
}

class MobileMoneyModeContent extends StatelessWidget {
  const MobileMoneyModeContent({
    super.key,
    required this.total,
    required this.currency,
  });

  final double? total;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateEscrowTag,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          context.l10n.bidCreateMobileMoneyModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        const OperatorChips(),
        const SizedBox(height: DonySpacing.md),
        _PanelAssurance(text: context.l10n.bidCreateRefundAssurance),
      ],
    );
  }
}

class CashModeContent extends StatelessWidget {
  const CashModeContent({
    super.key,
    required this.total,
    required this.currency,
  });

  final double? total;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null && currency != null) ...[
          _ModeAmountRow(
            total: total!,
            currency: currency!,
            tag: context.l10n.bidCreateHandToHandTag,
            amber: true,
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
        Text(
          context.l10n.bidCreateCashModeBody,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        // L'avertissement (D5) en encart ambré, dans la carte, jamais détaché.
        Container(
          padding: const EdgeInsets.all(DonySpacing.md),
          decoration: BoxDecoration(
            color: cs.warning.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(DonyRadius.md),
          ),
          child: const CashEscrowWarning(),
        ),
      ],
    );
  }
}

/// Montant en grand, et un tag qui dit l'essentiel en un mot : « Séquestre »
/// (l'argent est bloqué chez Yadony) ou « En main propre ».
class _ModeAmountRow extends StatelessWidget {
  const _ModeAmountRow({
    required this.total,
    required this.currency,
    required this.tag,
    this.amber = false,
  });

  final double total;
  final String currency;
  final String tag;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final tagColor = amber ? cs.warning : cs.primary;
    return Row(
      children: [
        Expanded(
          child: Text(
            formatPriceIn(total, currency),
            key: const Key('payment-panel-amount'),
            style: tt.headlineLarge?.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: cs.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.sm + 1,
            vertical: DonySpacing.xs,
          ),
          decoration: BoxDecoration(
            color: tagColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(DonyRadius.full),
          ),
          child: Text(
            tag.toUpperCase(),
            style: tt.labelSmall?.copyWith(
              color: tagColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}

// Couleurs de marque des opérateurs (comme _payPalGold dans la feuille de
// paiement) : reconnues avant d'être lues, jamais sémantiques.
const _orangeMoneyBrand = Color(0xFFFF7900);
const _mtnBrand = Color(0xFFFFCC00);
const _moovBrand = Color(0xFF0072BC);

class OperatorChips extends StatelessWidget {
  const OperatorChips({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: DonySpacing.xs + 2,
      runSpacing: DonySpacing.xs + 2,
      children: [
        _OperatorChip(
          label: 'Orange Money', // i18n-ignore — nom de marque
          brand: _orangeMoneyBrand,
        ),
        _OperatorChip(
          label: 'MTN', // i18n-ignore — nom de marque
          brand: _mtnBrand,
        ),
        _OperatorChip(
          label: 'Moov', // i18n-ignore — nom de marque
          brand: _moovBrand,
        ),
      ],
    );
  }
}

class _OperatorChip extends StatelessWidget {
  const _OperatorChip({required this.label, required this.brand});

  final String label;
  final Color brand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    // Un nœud par opérateur : lu seul, jamais fondu dans le libellé de la
    // carte qui le contient.
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.xs + 2,
          DonySpacing.xs + 1,
          DonySpacing.sm + 2,
          DonySpacing.xs + 1,
        ),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(DonyRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(shape: BoxShape.circle, color: brand),
            ),
            const SizedBox(width: DonySpacing.xs + 2),
            Text(
              label,
              style: tt.labelMedium?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelAssurance extends StatelessWidget {
  const _PanelAssurance({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        DonyIcon('shield-check', size: 14, color: cs.success),
        const SizedBox(width: DonySpacing.xs),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(
              color: cs.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Price breakdown ────────────────────────────────────────────────────────────

class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({
    super.key,
    required this.weightKg,
    required this.pricePerKg,
    required this.kgDisplay,
    required this.gridDisplay,
    required this.totalPrice,
    required this.currency,
    this.originalTotal,
    this.promoApplied = false,
    this.serviceFee,
  });

  final double weightKg;

  /// Tarif au kilo de la ligne poids. Sans grille : payé par l'expéditeur,
  /// commission comprise. Sous grille ([serviceFee] non nul) : net du
  /// voyageur, les frais de service s'ajoutant sur leur propre ligne.
  final double pricePerKg;

  /// Ligne poids (= [weightKg] × [pricePerKg]), commission comprise sans
  /// grille, au net sous grille.
  final double kgDisplay;

  /// Ligne articles, commission comprise sans grille, au net sous grille.
  final double gridDisplay;

  final double totalPrice;
  final double? originalTotal;
  final bool promoApplied;
  final String currency;

  /// Frais de service Yadony, sous grille de commission seulement : les
  /// lignes ci-dessus sont alors au net et cette ligne s'y ajoute. `null`
  /// sans grille, où les lignes portent déjà la commission (aucune ligne).
  final double? serviceFee;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final resolvedCurrency = SupportedCurrency.fromCodeOrDefault(currency);
    // Récap comptable : décimales toujours visibles, contrairement au compact
    // de [formatPriceIn] utilisé pour les prix unitaires de la même sheet.
    String fmt(num v) => CurrencyFormatter.format(v, resolvedCurrency);
    // L'économie n'est réelle que si le taux promo est strictement inférieur
    // au taux "sans promo" (originalTotal) — un code promo au même taux que
    // le taux global courant (ex. WELCOME05 = 5 % = taux par défaut actuel)
    // ne fait gagner rien, et l'afficher comme une remise serait trompeur.
    final savings = (promoApplied && originalTotal != null)
        ? originalTotal! - totalPrice
        : 0.0;
    final hasRealSavings = savings > 0.005;

    final lines = <Widget>[];
    if (weightKg > 0 && kgDisplay > 0) {
      lines.add(
        _line(
          tt,
          '${formatWeightValue(context.l10n.localeName, weightKg)} kg × '
          '${formatPriceIn(pricePerKg, currency)}',
          fmt(kgDisplay),
        ),
      );
    }
    if (gridDisplay > 0) {
      lines.add(
        _line(tt, context.l10n.bidCreateArticlesLineLabel, fmt(gridDisplay)),
      );
    }
    // Sans grille, pas de ligne de frais en addition : ils sont déjà compris
    // dans les lignes ci-dessus, l'ajouter les compterait deux fois. Leur
    // présence reste annoncée sous le total (« Frais de service Yadony
    // inclus »). Sous grille, les lignes sont au net et les frais s'ajoutent.
    final fee = serviceFee;
    if (fee != null) {
      lines.add(
        _line(
          tt,
          context.l10n.bidCreateServiceFeeLineLabel,
          serviceFeeAmountLabel(fee, currency),
          valueKey: const Key('bid-service-fee-amount'),
        ),
      );
    }
    // Sous grille, la ligne de frais est déjà après code : une ligne de
    // réduction en plus ferait sommer les lignes sous le total. La remise se
    // lit alors au prix barré.
    if (hasRealSavings && fee == null) {
      lines.add(
        _line(
          tt,
          context.l10n.bidCreatePromoDiscountLabel,
          '−${fmt(savings)}',
          valueColor: const Color(0xFF16A34A),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines) ...[l, const SizedBox(height: DonySpacing.xs)],
          if (lines.isNotEmpty) ...[
            Divider(color: cs.outline),
            const SizedBox(height: DonySpacing.xs),
          ],
          // Wrap plutôt que Row spaceBetween : ni le libellé (avec badge
          // promo) ni le prix (avec original barré) n'étaient contraints —
          // à 200 % leur somme peut dépasser la largeur de la carte. Sur
          // une ligne quand ça tient (rendu identique à 100 %), le prix
          // passe sous le libellé sinon.
          // SizedBox(width: double.infinity) : un Wrap seul ne s'étire pas
          // à la largeur du parent (Column crossAxisAlignment.start), donc
          // spaceBetween n'avait aucun espace libre à répartir et "Total"
          // se retrouvait collé au prix.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: DonySpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.bidCreateTotalLabel,
                      style: tt.titleLarge,
                    ),
                    // Le badge "Promo" ne s'affiche que si le code a
                    // réellement fait baisser le prix — sinon il
                    // annoncerait une remise qui n'existe pas.
                    if (hasRealSavings) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5EE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          context.l10n.bidCreatePromoBadge,
                          style: tt.labelSmall?.copyWith(
                            color: const Color(0xFF16A34A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (hasRealSavings) ...[
                      Text(
                        fmt(originalTotal!),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      fmt(totalPrice),
                      key: const Key('bid-total-amount'),
                      style: tt.titleLarge?.copyWith(color: cs.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (fee == null) ...[
            const SizedBox(height: DonySpacing.xs),
            Text(
              context.l10n.bidCreateServiceFeeIncludedLabel,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  // Expanded sur le libellé (variable, ex: "5.0 kg × 8.00€") plutôt qu'un
  // Row spaceBetween non contraint : à 200 % il passe à la ligne au lieu de
  // pousser le montant hors de la carte.
  Widget _line(
    TextTheme tt,
    String label,
    String value, {
    Color? valueColor,
    Key? valueKey,
  }) => Row(
    children: [
      Expanded(child: Text(label, style: tt.bodyMedium)),
      const SizedBox(width: DonySpacing.sm),
      Text(
        value,
        key: valueKey,
        style: tt.titleMedium?.copyWith(color: valueColor),
      ),
    ],
  );

  /// Libellé pourcentage : entier si rond, sinon 1 décimale virgule FR
  /// (ex. 0.05 → « 5 », 0.065 → « 6,5 »).
}
