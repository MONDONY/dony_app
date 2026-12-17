import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/highlighted_text.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/matching/presentation/widgets/rating_pending_pill.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// ── Status constants ──────────────────────────────────────────────────────────
const _kPending = 'PENDING';
const _kPaymentEscrowed = 'PAYMENT_ESCROWED';

// ─────────────────────────────────────────────────────────────────────────────
// BidCard — carte de demande (partagée entre la liste « Acceptées » et l'écran
// « À traiter »). Affiche les actions Refuser/Accepter quand le bid est en
// attente ET que les callbacks sont fournis ; sinon un badge de statut.
// ─────────────────────────────────────────────────────────────────────────────

class BidCard extends StatelessWidget {
  final BidModel bid;
  final bool isProcessing;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  /// « Poser une question » sous Refuser / Accepter, pour une demande en
  /// attente : ouvre la conversation du colis avant la réponse. `null` : pas
  /// de bouton (les écrans qui n'ouvrent pas de chat ne changent pas).
  final VoidCallback? onAskQuestion;

  /// Tap sur la carte. Par défaut, ouvre le détail du bid. Surchargé par les
  /// écrans qui doivent rafraîchir leur liste au retour du détail (où le statut
  /// du bid peut changer via accept/refus/scan).
  final VoidCallback? onTap;

  /// Requête de recherche courante — pour le surlignage. Vide hors recherche.
  final String query;

  /// Raison pour laquelle le serveur refuse pour de bon l'acceptation (trajet
  /// complet, trajet fermé…). Non nulle : « Accepter » est désactivé et la
  /// raison remplace le bandeau de paiement, « Refuser » reste possible.
  final String? acceptBlockedMessage;

  const BidCard({
    super.key,
    required this.bid,
    required this.isProcessing,
    this.onAccept,
    this.onReject,
    this.onAskQuestion,
    this.onTap,
    this.query = '',
    this.acceptBlockedMessage,
  });

  bool get _isPending =>
      bid.status == _kPending || bid.status == _kPaymentEscrowed;
  bool get _isPaymentEscrowed => bid.status == _kPaymentEscrowed;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final senderName = bid.senderDisplayName(l);

    final amount = bid.totalAmountEur != null
        ? formatPriceIn(bid.totalAmountEur!, bid.currency)
        : bid.pricePerKg != null
        ? formatPriceIn((bid.weightKg ?? 0) * bid.pricePerKg!, bid.currency)
        : '-';
    final content = bid.contentCategory ?? bid.description;
    // Catégories déclarées, découpées : on n'affiche que la première + un
    // « +N » pour le reste (le détail liste tout). Évite le débordement de la
    // ligne quand plusieurs catégories sont cochées.
    final categories =
        bid.contentCategory
            ?.split(',')
            .map((c) => c.trim())
            .where((c) => c.isNotEmpty)
            .map((c) => contentCategoryDisplayName(l, c))
            .toList() ??
        const <String>[];
    // Cette carte est lue par le voyageur : le numéro n'apparaît qu'à partir
    // de la remise.
    final trackingNumber = travelerVisibleTrackingNumber(bid);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DonyRadius.card),
        boxShadow: DonyShadow.sm,
      ),
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          onTap: onTap ?? () => context.push('/bids/${bid.id}', extra: bid),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DonyRadius.card),
              border: donyCardBorder(context),
            ),
            padding: const EdgeInsets.all(DonySpacing.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Ligne 1 : avatar + identité + montant ──────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DonyAvatar(name: senderName, imageUrl: bid.senderAvatarUrl),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HighlightedText(
                            text: senderName,
                            query: query,
                            style: tt.titleLarge,
                          ),
                          if (trackingNumber != null) ...[
                            const SizedBox(height: DonySpacing.xxs),
                            HighlightedText(
                              text: l.bidListCardTrackingNumberLabel(
                                trackingNumber,
                              ),
                              query: query,
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l.bidListCardAmountLabel,
                          style: tt.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: DonySpacing.xxs),
                        Text(
                          amount,
                          style: tt.titleLarge?.copyWith(color: cs.primary),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: DonySpacing.md),

                // ── Ligne 2 : pastilles méta ───────────────────────────
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [
                    _MetaPill(
                      iconAsset: 'scale',
                      label: bid.displayWeightKg != null
                          ? '${bid.displayWeightKg!.toStringAsFixed(0)} kg'
                          : bid.pricingMode == BidPricingMode.grid
                          ? l.bidListCardFlatRateLabel
                          : '-',
                    ),
                    if (bid.highValueParcel)
                      _MetaPill(
                        iconAsset: 'package',
                        label: context.l10n.parcelValueBadge,
                      ),
                    if (categories.isNotEmpty) ...[
                      // Achat en ligne : le nom d'un article.
                      DonyReplayMask(
                        enabled: bid.isShopping,
                        child: _MetaPill(
                          iconAsset: 'package',
                          label: categories.first,
                        ),
                      ),
                      if (categories.length > 1)
                        _MetaPill(label: '+${categories.length - 1}'),
                    ] else if (content != null && content.isNotEmpty)
                      DonyReplayMask(
                        enabled: bid.isShopping,
                        child: _ContentDescriptionPill(label: content),
                      ),
                  ],
                ),
                const SizedBox(height: DonySpacing.md),

                Divider(color: cs.outline, height: 1),
                const SizedBox(height: DonySpacing.md),

                // ── Bas : actions OU badge de statut ───────────────────
                if (_isPending && onAccept != null && onReject != null) ...[
                  _PaymentHint(
                    isCash: !_isPaymentEscrowed,
                    blockedMessage: acceptBlockedMessage,
                  ),
                  const SizedBox(height: DonySpacing.sm),
                  _PendingActions(
                    isProcessing: isProcessing,
                    onAccept: acceptBlockedMessage == null ? onAccept : null,
                    onReject: onReject!,
                    onAskQuestion: onAskQuestion,
                  ),
                ] else
                  Row(
                    children: [
                      _StatusDot(status: bid.status),
                      // Note de l'expéditeur en attente (FLUTTER-P2).
                      if (bidAwaitsRating(bid, asSender: false)) ...[
                        const SizedBox(width: DonySpacing.sm),
                        const RatingPendingPill(),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _MetaPill — pastille discrète (poids, contenu)
// ─────────────────────────────────────────────────────────────────────────────

class _MetaPill extends StatelessWidget {
  final String? iconAsset;
  final String label;

  const _MetaPill({required this.label, this.iconAsset});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconAsset != null) ...[
            DonyIcon(iconAsset!, size: 13, color: cs.onSurfaceVariant),
            const SizedBox(width: DonySpacing.xs),
          ],
          Text(
            label,
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ContentDescriptionPill — pastille contenu quand le bid n'a pas de catégories
// mais une description libre : bornée en largeur + ellipsis, jamais d'overflow.
// ─────────────────────────────────────────────────────────────────────────────

class _ContentDescriptionPill extends StatelessWidget {
  final String label;
  const _ContentDescriptionPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.sm,
          vertical: DonySpacing.xs,
        ),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(DonyRadius.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('package', size: 13, color: cs.onSurfaceVariant),
            const SizedBox(width: DonySpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PendingActions — Refuser + Accepter
// ─────────────────────────────────────────────────────────────────────────────

class _PendingActions extends StatelessWidget {
  final bool isProcessing;

  /// `null` : acceptation refusée pour de bon, bouton désactivé.
  final VoidCallback? onAccept;
  final VoidCallback onReject;
  final VoidCallback? onAskQuestion;

  const _PendingActions({
    required this.isProcessing,
    required this.onAccept,
    required this.onReject,
    required this.onAskQuestion,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Refuser | Accepter sur une ligne ; « Poser une question » pleine largeur
    // dessous : trois libellés ne tiennent pas côte à côte à 360 dp.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: DonyButton(
                label: l.bidListDeclineButton,
                variant: DonyButtonVariant.ghost,
                onPressed: isProcessing ? null : onReject,
              ),
            ),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: DonyButton(
                label: l.bidListAcceptButton,
                isLoading: isProcessing,
                onPressed: isProcessing ? null : onAccept,
              ),
            ),
          ],
        ),
        if (onAskQuestion != null) ...[
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            label: l.bidDetailAskQuestionButton,
            iconAsset: 'message-circle',
            variant: DonyButtonVariant.secondary,
            onPressed: isProcessing ? null : onAskQuestion,
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PaymentHint — bandeau « en attente de votre réponse » sur les bids en attente.
// Carte (escrow) : « 💳 Paiement reçu ». Cash : « 💵 Paiement en espèces ».
// ─────────────────────────────────────────────────────────────────────────────

class _PaymentHint extends StatelessWidget {
  final bool isCash;

  /// Refus définitif de l'acceptation : affiché à la place du bandeau.
  final String? blockedMessage;
  const _PaymentHint({required this.isCash, this.blockedMessage});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final blocked = blockedMessage;
    final iconAsset = blocked != null
        ? 'circle-alert'
        : isCash
        ? 'banknote'
        : 'lock';
    final label =
        blocked ??
        (isCash ? l.bidListCashPaymentHint : l.bidListEscrowPaymentHint);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
      ),
      child: Row(
        children: [
          DonyIcon(iconAsset, size: 14, color: cs.warning),
          const SizedBox(width: DonySpacing.xs),
          Flexible(
            child: Text(
              label,
              style: tt.labelMedium?.copyWith(color: cs.warning),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _StatusDot — badge « point coloré » (statuts post-acceptation)
// ─────────────────────────────────────────────────────────────────────────────

class _StatusDot extends StatelessWidget {
  final String status;
  const _StatusDot({required this.status});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    final (Color color, Color bg, String label) = switch (status) {
      'ACCEPTED' => (cs.success, cs.successLight, l.bidListStatusAccepted),
      // Voyageur vient d'accepter une offre mobile money, en attente du
      // séquestre par l'expéditeur (30 min) — jamais la chaîne brute
      // anglaise (régression staging).
      'AWAITING_PAYMENT' => (
        cs.warning,
        cs.warningLight,
        l.bidListStatusAwaitingPayment,
      ),
      'HANDED_OVER' => (
        cs.primary,
        cs.primaryContainer,
        l.bidListStatusHandedOver,
      ),
      'IN_TRANSIT' => (cs.info, cs.infoLight, l.bidListStatusInTransit),
      'ARRIVED' => (cs.info, cs.infoLight, l.bidListStatusArrived),
      'COMPLETED' => (cs.success, cs.successLight, l.bidListStatusDelivered),
      'NO_SHOW' => (cs.warning, cs.warningLight, l.bidListStatusNoShow),
      'PARCEL_REFUSED' => (
        cs.error,
        cs.errorLight,
        l.bidListStatusParcelRefused,
      ),
      'CANCELLED' => (
        cs.onSurfaceVariant,
        cs.surfaceContainerHighest,
        l.bidListStatusCancelled,
      ),
      _ => (cs.onSurfaceVariant, cs.surfaceContainerHighest, status),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: DonySpacing.xs + 2),
          Text(label, style: tt.labelMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}
