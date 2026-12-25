import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/share_position.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/data/cancellation_fee_coverage.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_fee_config_builder.dart';
import 'package:dony/features/cancellation/presentation/widgets/sender_cancel_confirm_dialog.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_accept_dispatch.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/amendment_entry.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/confirm_delete_bid.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/open_bid_conversation.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/recipient_change_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tile_sheets.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tiles.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/tracking_actions.dart';
import 'package:dony/features/matching/presentation/widgets/reject_reason_sheet.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ouvre le sheet d'options expéditeur (signaler / contacter / partager /
/// annuler / supprimer).
void showSenderOptionsSheet(BuildContext context, BidModel bid) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    // Jusqu'à huit entrées (signaler, contacter, partager, détails d'un achat,
    // modifier le destinataire, annuler, supprimer) : la hauteur par défaut
    // (9/16 de l'écran) ne suffit plus sur un petit téléphone, le contenu défile.
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SenderOptionsSheet(bid: bid, outerContext: context),
  );
}

/// Confirmation d'annulation d'une demande par l'expéditeur, avant remise du
/// colis (remboursement automatique, moins les frais d'annulation éventuels
/// que le dialogue annonce). Partagée entre la feuille d'options et la carte
/// « fenêtre de remise dépassée ». `context` doit voir le [BidBloc] de
/// l'écran de détail.
void showSenderCancelBidDialog(BuildContext context, BidModel bid) {
  final l = context.l10n;
  final bidBloc = context.read<BidBloc>();
  unawaited(
    showSenderCancelConfirmDialog(
      context,
      bid: bid,
      title: l.bidDetailCancelRequestLabel,
      body: l.bidDetailCancelConfirmBody,
      onConfirmed: () => bidBloc.add(
        BidCancelRequested(
          bid.id,
          actor: 'sender',
          // Achat resté à quai : « sans frais » ne vaut que sur ce trajet.
          shownTripId: bid.shopping?.nextTrip == null
              ? null
              : bid.announcementId,
        ),
      ),
    ),
  );
}

// ── Traveler PENDING bar ──────────────────────────────────────────────────────

class TravelerPendingBar extends StatelessWidget {
  final BidModel bid;
  final bool isLoading;

  /// « Poser une question » sous Refuser / Accepter. Faux dans le chat du colis,
  /// où le voyageur est déjà en train de poser ses questions.
  final bool showAskQuestion;

  const TravelerPendingBar({
    super.key,
    required this.bid,
    required this.isLoading,
    this.showAskQuestion = true,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final h = DonyLayout.hPadding(context);
    return Container(
      color: cs.surface,
      padding: EdgeInsets.fromLTRB(
        h,
        DonySpacing.base,
        h,
        MediaQuery.of(context).padding.bottom + DonySpacing.base,
      ),
      // Refuser (1/3) | Accepter (2/3), deux DonyButton de 52 px sur une ligne,
      // puis « Poser une question » pleine largeur dessous : trois libellés ne
      // tiennent pas côte à côte à 360 dp, on les empile (principal en haut).
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: DonyButton(
                  label: l.bidDetailDeclineRequestButton,
                  // Sans icône : à 360 dp, 1/3 de la ligne laisse 70 px au contenu
                  // du bouton ; l'icône (22 px) forcerait « Refuser » / « Decline »
                  // à rétrécir dans le FittedBox du DonyButton.
                  variant: DonyButtonVariant.destructiveGhost,
                  onPressed: isLoading
                      ? null
                      : () => _showRejectDialog(context),
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                flex: 2,
                child: DonyButton(
                  label: l.bidDetailAcceptRequestButton,
                  iconAsset: 'check',
                  variant: DonyButtonVariant.success,
                  isLoading: isLoading,
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (!await confirmBidAccept(context, bid)) {
                            return;
                          }
                          if (context.mounted) dispatchBidAccept(context, bid);
                        },
                ),
              ),
            ],
          ),
          if (showAskQuestion) ...[
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              label: l.bidDetailAskQuestionButton,
              iconAsset: 'message-circle',
              variant: DonyButtonVariant.secondary,
              onPressed: isLoading
                  ? null
                  : () => context.read<ConversationOpenBloc>().add(
                      PendingBidQuestionOpenRequested(bid.id),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(BuildContext context) async {
    // La feuille vit sur le navigateur racine, sans le BidBloc du détail : le
    // refus est dispatché via le [context] capturé, une fois la feuille fermée.
    final reason = await RejectReasonSheet.show(context);
    if (reason == null || !context.mounted) return;
    context.read<BidBloc>().add(
      BidRejectRequested(bid.id, reason: reason.code),
    );
  }
}

// ── Confirm presence bar ──────────────────────────────────────────────────────

class ConfirmPresenceBar extends StatelessWidget {
  final BidModel bid;
  final bool isLoading;

  const ConfirmPresenceBar({
    super.key,
    required this.bid,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    return Container(
      color: cs.surface,
      padding: EdgeInsets.fromLTRB(
        h,
        DonySpacing.base,
        h,
        MediaQuery.of(context).padding.bottom + DonySpacing.base,
      ),
      child: DonyButton(
        label: context.l10n.bidDetailConfirmPresence,
        iconAsset: 'map-pin',
        onPressed: isLoading
            ? null
            : () => context.read<BidBloc>().add(
                BidConfirmPresenceRequested(bid.id),
              ),
        isLoading: isLoading,
      ),
    );
  }
}

// ── Private helpers ───────────────────────────────────────────────────────────

class _SenderOptionsSheet extends StatelessWidget {
  final BidModel bid;
  final BuildContext outerContext;

  const _SenderOptionsSheet({required this.bid, required this.outerContext});

  @override
  Widget build(BuildContext context) => CancellationFeeConfigBuilder(
    builder: (context, config) =>
        _build(context, covered: isCoveredByCancellationFee(bid, config)),
  );

  /// [covered] : le colis peut porter des frais d'annulation, les
  /// sous-titres des annulations ne promettent plus un remboursement entier.
  Widget _build(BuildContext context, {required bool covered}) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    final h = DonyLayout.hPadding(context);
    // Achat en ligne reçu conforme : plus d'annulation depuis l'app (409
    // `shopping-cancel-after-reception`), « Signaler un problème » la remplace.
    final cancelLocked = shoppingCancelLocked(bid);
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(h, 0, h, bottomPad + DonySpacing.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: DonySpacing.md),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(l.bidDetailOptionsTitle, style: tt.headlineMedium),
            const SizedBox(height: DonySpacing.base),
            _OptionTile(
              iconAsset: 'flag',
              iconColor: cs.error,
              iconBg: cs.errorLight,
              label: bid.isShopping
                  ? l.shoppingReportProblem
                  : l.bidDetailReportTripLabel,
              subtitle: l.bidDetailReportSubtitle,
              onTap: () {
                context.pop();
                _showReportSheet(outerContext);
              },
            ),
            const SizedBox(height: DonySpacing.sm),
            _OptionTile(
              iconAsset: 'message-circle',
              iconColor: cs.primary,
              iconBg: cs.primaryContainer,
              label: l.bidDetailContactTravelerLabel,
              subtitle: l.bidDetailContactTravelerSubtitle,
              onTap: () {
                context.pop();
                openBidConversation(outerContext, bid);
              },
            ),
            const SizedBox(height: DonySpacing.sm),
            if (bid.trackingToken != null) ...[
              _OptionTile(
                iconAsset: 'share-curved',
                iconColor: cs.primary,
                iconBg: cs.primaryContainer,
                label: l.bidDetailShareTracking,
                subtitle: l.bidDetailShareTrackingSubtitle,
                onTap: () {
                  final origin = sharePositionOriginFor(context);
                  context.pop();
                  shareTrackingLink(bid, sharePositionOrigin: origin);
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            // Achat en ligne sur un seul écran : il n'a plus la grille « Votre
            // envoi », ces deux feuilles s'ouvrent d'ici. « Colis et
            // destinataire » seulement quand la ligne « Retiré par … » ouvre
            // « Prévenir » à sa place.
            if (shoppingParcelHasTabs(bid)) ...[
              if (senderTilesFor(bid).contains(SenderTile.prevenir)) ...[
                _OptionTile(
                  iconAsset: 'package',
                  iconColor: cs.primary,
                  iconBg: cs.primaryContainer,
                  label: l.senderTileColis,
                  subtitle: l.shoppingParcelRecipientHint,
                  onTap: () => _openTile(context, SenderTile.colis),
                ),
                const SizedBox(height: DonySpacing.sm),
              ],
              _OptionTile(
                iconAsset: 'file-text',
                iconColor: cs.primary,
                iconBg: cs.primaryContainer,
                label: l.bidDetailMoreDetails,
                subtitle: l.senderTileDetailsSubtitle,
                onTap: () => _openTile(context, SenderTile.details),
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            if (bid.canChangeRecipient) ...[
              _OptionTile(
                iconAsset: 'square-pen',
                iconColor: cs.primary,
                iconBg: cs.primaryContainer,
                label: l.recipientChangeTitle,
                subtitle: l.recipientChangeOptionSubtitle,
                onTap: () {
                  context.pop();
                  openRecipientChangeSheet(outerContext, bid);
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            if (AmendmentEntry.shouldShow(bid)) ...[
              _OptionTile(
                iconAsset: 'plus',
                iconColor: cs.primary,
                iconBg: cs.primaryContainer,
                label: l.amendmentSheetTitle,
                subtitle: l.amendmentEntryButton,
                onTap: () {
                  context.pop();
                  unawaited(AmendmentEntry.open(outerContext, bid));
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            if (bid.canCancelBeforeHandover && !cancelLocked) ...[
              _OptionTile(
                iconAsset: 'ban',
                iconColor: cs.error,
                iconBg: cs.errorLight,
                label: l.bidDetailCancelRequestLabel,
                // Avant l'acceptation (PENDING, PAYMENT_ESCROWED), aucun
                // frais n'est possible : le texte d'avant reste vrai. Achat
                // resté à quai : il s'annule sans frais.
                subtitle:
                    covered &&
                        bid.status == 'ACCEPTED' &&
                        !shoppingIsDeferred(bid)
                    ? l.bidDetailCancelRefundAutoSubtitleWithFee
                    : l.bidDetailCancelRefundAutoSubtitle,
                onTap: () {
                  context.pop();
                  showSenderCancelBidDialog(outerContext, bid);
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            // Annulation après remise (D5) — colis déjà chez le voyageur, avant le
            // départ. L'expéditeur récupère son colis via le code de retour.
            if (bid.canCancelAfterHandover && !cancelLocked) ...[
              _OptionTile(
                iconAsset: 'ban',
                iconColor: cs.error,
                iconBg: cs.errorLight,
                label: l.bidDetailCancelRequestLabel,
                subtitle: covered
                    ? l.bidDetailCancelAfterHandoverOptionSubtitleWithFee
                    : l.bidDetailCancelAfterHandoverOptionSubtitle,
                onTap: () {
                  context.pop();
                  _showAfterHandoverCancelDialog(outerContext);
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            if (cancelLocked &&
                (bid.canCancelBeforeHandover ||
                    bid.canCancelAfterHandover)) ...[
              Padding(
                key: const Key('shopping-cancel-locked'),
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.xs,
                  vertical: DonySpacing.sm,
                ),
                child: Text(
                  l.shoppingCancelLocked,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            // « Supprimer cette demande » a quitté le footer : le menu la
            // propose pour tous les envois clos (COMPLETED, REJECTED,
            // CANCELLED, NO_SHOW, EXPIRED, PARCEL_REFUSED).
            if (kEnvoisPasses.contains(bid.status)) ...[
              _OptionTile(
                iconAsset: 'trash-2',
                iconColor: cs.error,
                iconBg: cs.errorLight,
                label: l.bidDetailDeleteRequest,
                subtitle: l.bidDetailRemoveFromHistorySubtitle,
                onTap: () {
                  context.pop();
                  confirmDeleteBid(outerContext, bid);
                },
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
          ],
        ),
      ),
    );
  }

  /// Ferme le menu, puis ouvre la feuille de [tile] avec le contexte de
  /// l'écran.
  void _openTile(BuildContext context, SenderTile tile) {
    context.pop();
    unawaited(openSenderTileSheet(outerContext, bid, tile, source: 'menu'));
  }

  /// Signalement réel du trajet (bid) — délègue au flux existant
  /// (IncidentReportScreen) plutôt que de réimplémenter un formulaire
  /// parallèle qui n'appelait jamais l'API : voir profile_public_screen.dart
  /// pour le même patron sur le signalement d'un utilisateur.
  void _showReportSheet(BuildContext context) {
    context.push(
      '/settings/report-incident',
      extra: {'targetType': IncidentTargetType.bid, 'targetId': bid.id},
    );
  }

  /// Annulation après remise (D5), avant le départ. Avec des frais, le corps
  /// ne promet plus un remboursement intégral : le bloc des frais dit ce qui
  /// est rendu. Aperçu illisible : « moins d'éventuels frais d'annulation ».
  /// L'annulation avant remise n'a pas ce corps de repli : le sien ne promet
  /// aucun remboursement.
  void _showAfterHandoverCancelDialog(BuildContext context) {
    final l = context.l10n;
    final cancellationBloc = context.read<CancellationBloc>();
    unawaited(
      showSenderCancelConfirmDialog(
        context,
        bid: bid,
        title: l.bidDetailCancelAfterHandoverTitle,
        body: l.bidDetailCancelAfterHandoverBody,
        bodyWithFee: l.bidDetailCancelAfterHandoverBodyWithFee,
        bodyUnknownFee: l.bidDetailCancelAfterHandoverBodyUnknownFee,
        onConfirmed: () => cancellationBloc.add(
          CancelAfterHandoverRequested(bid.id, actor: 'sender'),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String iconAsset;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.iconAsset,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(DonySpacing.md),
        decoration: BoxDecoration(
          color: donyInsetCardColor(context),
          borderRadius: BorderRadius.circular(DonyRadius.lg),
          border: donyCardBorder(context),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DonySpacing.sm),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(DonyRadius.sm),
              ),
              child: DonyIcon(iconAsset, color: iconColor, size: 18),
            ),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: tt.titleSmall?.copyWith(color: cs.onSurface),
                  ),
                  Text(
                    subtitle,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            DonyIcon('chevron-right', color: cs.onSurfaceVariant, size: 18),
          ],
        ),
      ),
    );
  }
}
