import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/declaration_card.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/bid_detail_section.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/next_action.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/next_action_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/paiement_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_locations_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/prevenir_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_alerts.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_info_cards.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_sticky_bar.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tile_sheets.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tiles.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/voyageur_contact_card.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/matching/presentation/widgets/tool_status_badge.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/presentation/shopping_order_reminder_banner.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_section.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/features/shopping/presentation/shopping_waiting_card.dart';
import 'package:dony/features/shopping/presentation/track/shopping_deferred_cards.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/features/video_modal/data/models/parcel_role.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Corps de l'écran « Détail d'envoi » (vue expéditeur).
///
/// Ordre : achat en ligne seulement, en-tête d'étapes puis carte d'attente
/// ou rappel de commande ; billet de colis ; carte « prochaine action »
/// ([NextActionCard], rien quand [nextActionFor] ne rend rien) ; « À
/// traiter » (seulement s'il y
/// a quelque chose : cartes d'alerte, puis grille des tuiles des demandes qui
/// attendent une réponse, chacune ouvrant son bottom sheet par
/// [openSenderTodoSheet]) ;
/// informations (supplément, modification ou report sans réponse attendue,
/// consignes de retrait) ; carte voyageur ; carte paiement ; grille de tuiles
/// « Votre envoi » (Prévenir, Suivi ou Lieux, Colis et destinataire, Plus de
/// détails), chacune ouvrant un bottom sheet ([openSenderTileSheet]) ; cellule
/// « le voyageur ne livre pas » ; badge d'évaluation si déjà notée.
///
/// Requiert les BLoCs ambiants suivants (fournis par l'écran parent) :
///   - [CancellationBloc] (via [SenderHeroCard]),
///   - [ConversationOpenBloc] (via [VoyageurContactCard]),
///   - [TrackingBloc] / [BidBloc] (via le talon QR du billet et les sheets).
///
/// ## Animations
/// Le stagger d'entrée (fadeIn + slideY décalé de 60 ms × index) est joué
/// **une seule fois** grâce au flag [_SenderDetailBodyState._playEntrance].
/// Les rebuilds suivants (polling du parent) rendent les cartes sans
/// re-déclencher l'animation — flag passé à `false` après la durée totale du
/// stagger, sans `setState` (pas de rebuild superflu).
class SenderDetailBody extends StatefulWidget {
  final BidModel bid;

  /// Ouvert depuis la notification `BID_SUPPLEMENT_REQUESTED`
  /// (`?action=supplement`) : l'encart du supplément est amené à l'écran au
  /// premier affichage où il existe.
  final bool focusSupplement;

  /// Ouvert depuis une notification de modification
  /// (`?action=amendment`) : le sheet de la tuile « Modification du colis »
  /// s'ouvre de lui-même si la demande attend l'expéditeur, sinon la carte
  /// d'information est amenée à l'écran.
  final bool focusAmendment;

  /// Paiement lu par l'écran (null tant qu'il n'est pas lu) : la carte
  /// Paiement dit ainsi un paiement échoué plutôt qu'un séquestre.
  final PaymentModel? existingPayment;

  /// La lecture du paiement est terminée ([existingPayment] null veut alors
  /// dire « introuvable ») : avec lui, le corps sait si le footer propose le
  /// QR du colis ou le laisse au talon ([SenderStickyBar.leavesQrToTalon]).
  final bool paymentLoaded;

  const SenderDetailBody({
    super.key,
    required this.bid,
    this.focusSupplement = false,
    this.focusAmendment = false,
    this.existingPayment,
    this.paymentLoaded = false,
  });

  @override
  State<SenderDetailBody> createState() => _SenderDetailBodyState();
}

class _SenderDetailBodyState extends State<SenderDetailBody> with SenderAlerts {
  @override
  BidModel get alertsBid => widget.bid;

  @override
  bool get alertsFocusSupplement => widget.focusSupplement;

  @override
  bool get alertsFocusAmendment => widget.focusAmendment;

  /// `true` uniquement lors du premier build : déclenche le stagger d'entrée.
  ///
  /// Passé à `false` après la durée totale du stagger (sans [setState] pour
  /// ne pas provoquer un rebuild parasite). Le prochain rebuild naturel du
  /// parent (polling 10 s → BidDetailLoaded) lira ce flag à `false` et
  /// affichera les cartes directement, sans rejouer l'animation.
  bool _playEntrance = true;

  /// Timer utilisé pour désactiver le stagger après la durée totale.
  /// Annulé dans [dispose] pour éviter les timers pendants en test.
  Timer? _entranceTimer;

  /// Statuts où la tuile Suivi porte la pastille « Étape en cours ».
  static const _inProgressStatuses = <String>{
    'HANDED_OVER',
    'IN_TRANSIT',
    'ARRIVED',
  };

  @override
  void initState() {
    super.initState();
    // Durée totale = délai max (60 ms × 7, index plafonné) + durée fadeIn
    // (300 ms) + marge (50 ms).
    // Après ce délai, le flag est mis à false SANS setState : on ne veut pas
    // déclencher un rebuild ici, juste que le prochain rebuild (polling parent)
    // saute le stagger.
    const total = Duration(milliseconds: 60 * 7 + 300 + 50);
    _entranceTimer = Timer(total, () {
      _playEntrance = false;
    });
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    super.dispose();
  }

  /// Tuile de la grille « Votre envoi ». Le tap ouvre le sheet avec le contexte
  /// de ce `State` (jamais celui de la tuile) : la liste des tuiles change au
  /// rafraîchissement du colis, et le sheet ne doit pas dépendre d'une tuile
  /// qui disparaît (frise, modification du colis ouvertes après la fermeture).
  Widget _tileFor(SenderTile tile) {
    final bid = widget.bid;
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final summary = SenderHeroCard.statusLine(context, bid);
    final weight = bid.displayWeightKg;
    final recipient = bid.recipientName?.trim();

    final (iconName, label, color) = switch (tile) {
      SenderTile.prevenir => (
        'message-circle',
        l.recipientNotifyTitle(PrevenirDestinataire.displayName(l, bid)),
        cs.primary,
      ),
      SenderTile.suivi => ('route', l.senderTileSuivi, cs.secondary),
      SenderTile.lieux => ('map-pin', l.senderTileLieux, cs.secondary),
      SenderTile.colis => ('package', l.senderTileColis, cs.primary),
      SenderTile.details => ('file-text', l.bidDetailMoreDetails, cs.primary),
    };

    final subtitle = switch (tile) {
      SenderTile.prevenir =>
        PrevenirDestinataire.withCode(bid)
            ? l.senderTilePrevenirCode
            : l.senderTilePrevenirLink,
      SenderTile.suivi => summary,
      // Lieux avec magasin : le ou les noms des magasins, plus parlants que
      // l'état général (déjà sur la tuile Suivi et dans le hero).
      SenderTile.lieux => ParcelLocationsCard.storeNames(bid) ?? summary,
      SenderTile.colis =>
        weight == null
            ? null
            : (recipient == null || recipient.isEmpty)
            ? formatWeightKg(l, weight)
            : l.senderTileColisSubtitle(formatWeightKg(l, weight), recipient),
      SenderTile.details => l.senderTileDetailsSubtitle,
    };

    final badge = switch (tile) {
      SenderTile.prevenir when PrevenirDestinataire.withCode(bid) => _badge(
        l.senderTileBadgeCodeReady,
        ToolStatusTone.ready,
      ),
      SenderTile.suivi when _inProgressStatuses.contains(bid.status) => _badge(
        l.senderTileBadgeCurrentStep,
        ToolStatusTone.inProgress,
      ),
      _ => null,
    };

    return DonyActionTile(
      key: Key('sender-tile-${tile.name}'),
      iconName: iconName,
      label: label,
      subtitle: subtitle,
      color: color,
      badge: badge,
      onTap: () => unawaited(openSenderTileSheet(context, bid, tile)),
    );
  }

  Widget _badge(String label, ToolStatusTone tone) => ToolStatusBadge(
    ready: tone == ToolStatusTone.ready,
    tone: tone,
    label: label,
    semanticsLabel: label,
  );

  @override
  Widget build(BuildContext context) {
    final h = DonyLayout.hPadding(context);
    final status = widget.bid.status;
    final l = context.l10n;
    final bid = widget.bid;
    // « À traiter » et informations, partagées avec la fiche d'un achat.
    final alerts = senderAlertSections();

    ShoppingReachedLog.log(
      context,
      bidId: bid.id,
      step: shoppingReachedStepOf(bid),
      merchantCode: bid.shopping?.merchantCode,
      merchantName: bid.shopping?.merchantName,
    );

    // Prochaine action (rappels à chaque étape du colis), juste sous le
    // billet. Rien pendant une remise bloquée par une absence examinée par
    // l'équipe : « Préparez la remise » contredirait la carte du blocage.
    final nextAction =
        SenderHandoverBlockedCard.shouldShow(bid) ||
            PrevenirDestinataire.showsDeclined(bid)
        ? null
        : nextActionFor(
            NextActionInput(
              status: status,
              role: ParcelRole.sender,
              recipientIsSender: bid.recipientIsSender,
              travelerName: bid.travelerName ?? '',
              senderName: bid.senderName ?? '',
              recipientName: bid.recipientName ?? '',
              arrivalCity: bid.arrivalCity ?? '',
              isShopping: bid.isShopping,
            ),
          );

    // Achat en ligne : étape du parcours et son titre (rien pour un colis
    // ordinaire, ni une fois le colis arrivé : la frise du billet le dit).
    final shoppingJourney = shoppingJourneyOf(bid);
    // Suivi en quatre dates dans le billet, une fois la commande passée : il
    // dit déjà où est le colis, le titre des étapes le répéterait.
    final shoppingTrack = shoppingTrackOf(bid);

    // Chaque section porte une clé : l'apparition ou la disparition de
    // « À traiter » ne remonte ni le voyageur, ni le paiement, ni la grille.
    final children = <(String, Widget)>[
      // Achat en ligne : les trois étapes et l'état du colis, puis l'attente
      // de la réponse du voyageur ou le rappel d'enregistrer la commande.
      if (shoppingJourney != null)
        (
          'shopping-progress',
          ShoppingStepsHeader(
            step: shoppingJourney.step,
            done: shoppingJourney.done,
            title: shoppingTrack == null ? shoppingJourney.title : null,
          ),
        ),
      if (ShoppingWaitingCard.shows(bid))
        ('shopping-waiting', ShoppingWaitingCard(bid: bid)),
      if (ShoppingOrderReminderBanner.shows(bid))
        (
          'shopping-reminder',
          ShoppingOrderReminderBanner(
            bid: bid,
            onRegister: () => unawaited(openShoppingOrderSheet(context, bid)),
          ),
        ),
      // ColisBillet possède déjà son propre .animate().fadeIn().slideY()
      // en interne (colis_billet.dart:53). On ne lui applique PAS le stagger ici
      // pour éviter une double animation (fade × fade + slide × slide).
      (
        'billet',
        ColisBillet(
          bid: bid,
          isSender: true,
          showQrInTalon: SenderStickyBar.leavesQrToTalon(
            bid,
            paymentLoaded: widget.paymentLoaded,
            existingPayment: widget.existingPayment,
          ),
        ),
      ),
      // Achat arrivé après le départ du voyageur : attendre ou annuler.
      if (ShoppingDeferredChoiceCard.shows(bid))
        ('shopping-deferred', ShoppingDeferredChoiceCard(bid: bid)),
      if (nextAction != null)
        ('next-action', NextActionCard(action: nextAction)),
      // Achat en ligne : adresse du voyageur à copier, commandes, réception.
      if (ShoppingSenderSection.shows(bid))
        ('shopping', ShoppingSenderSection(bid: bid)),
      if (ShoppingLateCard.shows(bid, shoppingTrack))
        ('shopping-late', ShoppingLateCard(bid: bid)),
      // « J'ai donné mon colis » (déclaration sans QR, yadony-back #809).
      if (DeclarationCard.shows(bid, isSender: true))
        ('declaration', DeclarationCard(bid: bid, isSender: true)),
      ...alerts,
      // Profil du voyageur à tous les statuts ; les boutons de contact
      // n'apparaissent qu'une fois la demande acceptée.
      ('voyageur', VoyageurContactCard(bid: bid)),
      (
        'paiement',
        PaiementCard(bid: bid, existingPayment: widget.existingPayment),
      ),
      (
        'shipment',
        BidDetailSection(
          title: l.bidDetailSectionShipment,
          spacing: DonySpacing.md,
          children: [
            DonyActionTileGrid(
              tiles: [for (final tile in senderTilesFor(bid)) _tileFor(tile)],
            ),
          ],
        ),
      ),
      if (status == 'COMPLETED' && bid.senderHasRated)
        ('rating', const RatingDoneBadge()),
    ];

    // Stagger d'entrée : joué une seule fois (flag _playEntrance).
    // Le billet (ColisBillet) est exclu du stagger car il anime déjà en
    // interne. Les autres enfants entrent en fondu + glissement, décalés de
    // 60 ms × i.
    final staggered = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      final (name, child) = children[i];
      final Widget shown;
      if (_playEntrance && name != 'billet') {
        // Délai plafonné à l'index 7 : la durée totale du timer ci-dessus
        // reste vraie quel que soit le nombre de cartes.
        final delay = (60 * (i > 7 ? 7 : i)).ms;
        shown = child
            .animate()
            .fadeIn(duration: 300.ms, delay: delay)
            .slideY(begin: 0.04, curve: Curves.easeOutCubic, delay: delay);
      } else {
        shown = child;
      }
      staggered.add(KeyedSubtree(key: ValueKey(name), child: shown));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(h, DonySpacing.lg, h, 100),
      child: DonyLayout.constrained(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.base,
          children: staggered,
        ),
      ),
    );
  }
}

// ── Badge « Évaluation envoyée » ───────────────────────────────────────────────

/// Pill affichée à l'expéditeur lorsque l'évaluation du voyageur a déjà été
/// soumise (`bid.senderHasRated == true`, statut COMPLETED).
class RatingDoneBadge extends StatelessWidget {
  const RatingDoneBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.base,
          vertical: DonySpacing.sm,
        ),
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('circle-check', size: 16, color: cs.primary),
            const SizedBox(width: DonySpacing.xs),
            Flexible(
              child: Text(
                context.l10n.bidDetailRatingSentBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
