import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/cancellation/presentation/widgets/delivery_noshow_cta_cell.dart';
import 'package:dony/features/cancellation/presentation/widgets/delivery_noshow_procedure_card.dart';
import 'package:dony/features/matching/data/models/bid_amendment.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/arrival_instructions_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/amendment_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/bid_detail_section.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_info_cards.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_todo_sheets.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_todo_tiles.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/supplement_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/todo_action_tile.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/todo_tile_views.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/trip_reschedule_card.dart';
import 'package:dony/features/shopping/presentation/shopping_refused_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_stray_notice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Ce que l'expéditeur doit traiter ou savoir d'un colis, partagé par sa fiche
/// (`SenderDetailBody`) et par celle d'un achat en ligne
/// (`ShoppingParcelBody`) : la section « À traiter » (cartes d'alerte, puis
/// tuiles des demandes qui attendent une réponse) et les cartes
/// d'information sans réponse attendue.
///
/// Porte aussi l'arrivée par notification (`?action=supplement`,
/// `?action=amendment`), jouée une seule fois, et la mesure d'affichage des
/// tuiles, une fois par colis, tuile et statut pour cet écran.
mixin SenderAlerts<T extends StatefulWidget> on State<T> {
  /// Statuts où les instructions de retrait s'affichent.
  static const _activeStatuses = <String>{
    'ACCEPTED',
    'HANDED_OVER',
    'IN_TRANSIT',
    'ARRIVED',
    'COMPLETED',
    'DELIVERED',
  };

  /// Colis de la fiche.
  BidModel get alertsBid;

  /// L'encart du supplément est amené à l'écran au premier affichage où il
  /// existe.
  bool get alertsFocusSupplement;

  /// La modification du colis s'ouvre, ou sa carte est amenée à l'écran.
  bool get alertsFocusAmendment;

  /// Encart du supplément, cible de [alertsFocusSupplement].
  final _supplementKey = GlobalKey();
  bool _supplementFocused = false;

  /// Encart de la modification, cible de [alertsFocusAmendment].
  final _amendmentKey = GlobalKey();
  bool _amendmentFocused = false;

  /// Mesure d'affichage des tuiles « À traiter ».
  final _todoViews = TodoTileViewLog();

  /// Amène l'encart du supplément à l'écran une seule fois, dès qu'il existe
  /// (le colis arrive souvent après le premier affichage, lien profond).
  void _maybeFocusSupplement() {
    if (!alertsFocusSupplement ||
        _supplementFocused ||
        !SupplementSenderCard.shouldShow(alertsBid)) {
      return;
    }
    _supplementFocused = true;
    _scrollTo(_supplementKey);
  }

  /// `?action=amendment`, une seule fois, au premier colis chargé : demande où
  /// l'expéditeur a un geste à faire → le sheet de sa tuile s'ouvre (comme
  /// `?action=new-code`) ; demande en commission chez le voyageur ou close →
  /// la carte d'information est amenée à l'écran ; aucune demande → rien.
  void _maybeFocusAmendment({required bool needsReply}) {
    final bid = alertsBid;
    // Consommé dès le premier colis chargé, qu'il y ait une demande ou non :
    // une demande créée plus tard (relevé) n'ouvre pas de sheet toute seule.
    // Le corps ne reçoit jamais de squelette : l'écran affiche le sien
    // (`DonyDetailSkeleton`) tant que le colis n'est pas chargé.
    if (!alertsFocusAmendment || _amendmentFocused) return;
    _amendmentFocused = true;
    if (!needsReply) {
      if (AmendmentSenderCard.shouldShow(bid)) _scrollTo(_amendmentKey);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Une autre feuille déjà ouverte par-dessus la fiche : on n'empile pas.
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      unawaited(
        openSenderTodoSheet(
          context,
          bid,
          SenderTodoTile.amendment,
          source: TodoSource.link,
        ),
      );
    });
  }

  void _scrollTo(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.1,
      );
    });
  }

  /// Tuile de la section « À traiter » : pastille ambre, résumé de ce qui est
  /// attendu. Le tap ouvre le sheet avec le contexte de ce `State`, jamais
  /// celui de la tuile : elle disparaît dès que la demande est traitée.
  Widget _todoTileFor(SenderTodoTile tile, BidAmendment? openAmendment) {
    final bid = alertsBid;
    final l = context.l10n;
    return todoActionTile(
      context,
      role: 'sender',
      tile: tile.name,
      iconName: switch (tile) {
        SenderTodoTile.amendment => 'scale',
        SenderTodoTile.reschedule => 'calendar-sync',
        SenderTodoTile.recipient => 'user-plus',
      },
      label: senderTodoTitle(l, tile),
      subtitle: senderTodoSummary(l, bid, tile, open: openAmendment),
      // L'échéance du report, avec le jour de la semaine, reste entière à
      // 360 dp et texte agrandi.
      subtitleMaxLines: tile == SenderTodoTile.reschedule ? 3 : 2,
      badge: senderTodoBadge(l, bid, tile, open: openAmendment),
      onTap: () => unawaited(openSenderTodoSheet(context, bid, tile)),
    );
  }

  /// Sections à poser dans la fiche, chacune sous sa clé : `todo` (« À
  /// traiter ») s'il y a quelque chose à traiter, puis les informations. À
  /// appeler une fois par construction.
  List<(String, Widget)> senderAlertSections() {
    final l = context.l10n;
    final bid = alertsBid;
    // Modification ouverte, lue une fois pour toute la construction.
    final openAmendment = openAmendmentOf(bid);
    final amendmentReply =
        senderAmendmentGesture(openAmendment) != SenderAmendmentGesture.none;
    _maybeFocusSupplement();
    _maybeFocusAmendment(needsReply: amendmentReply);

    // Supplément : sous « À traiter » tant qu'il attend une réponse, sinon
    // simple information juste après, sans titre. La clé de focus suit la
    // carte d'un côté comme de l'autre.
    final supplement = SupplementSenderCard.shouldShow(bid)
        ? SupplementSenderCard(key: _supplementKey, bid: bid)
        : null;
    final supplementReply =
        supplement != null && SupplementSenderCard.needsReply(bid);
    // Modification : tuile « À traiter » tant que l'expéditeur a un geste à
    // faire (annuler, payer), sinon carte d'information (en commission chez
    // le voyageur, ou close ; cible du défilement `?action=amendment`).
    final amendment = AmendmentSenderCard.shouldShow(bid) && !amendmentReply
        ? AmendmentSenderCard(key: _amendmentKey, bid: bid)
        : null;

    // Report : tuile « À traiter » tant que la décision est ouverte, sinon
    // carte d'information sans titre.
    final reschedule =
        TripRescheduleCard.shouldShow(bid) &&
            !TripRescheduleCard.needsReply(bid)
        ? TripRescheduleCard(bid: bid, isSender: true)
        : null;

    // Demandes qui attendent une réponse : une tuile chacune (modification,
    // report, destinataire à remplacer), sous les cartes d'alerte.
    final todoTiles = senderTodoTilesFor(bid, open: openAmendment);
    // Mesure d'affichage de chaque tuile, plus celle de la carte qu'elle
    // reprend ([senderTodoViewed]), une fois chacune pour cet écran.
    _todoViews.logAll(context, bid.id, [
      for (final tile in todoTiles) ...[
        senderTodoShown(tile, bid, open: openAmendment),
        ?senderTodoViewed(tile, bid, open: openAmendment),
      ],
    ]);

    // « À traiter » ne réunit que ce qui attend une réponse ou une action :
    // les cartes d'alerte, puis la grille des tuiles.
    final actions = <Widget>[
      if (SenderHeroCard.hasAction(bid)) SenderHeroCard(bid: bid),
      if (supplementReply) supplement,
      // Destinataire absent signalé par le voyageur (FLUTTER-E2) : nouveau
      // rendez-vous, changement de destinataire, garde, colis non réclamé.
      if (DeliveryNoShowProcedureCard.shouldShow(bid, isSender: true))
        DeliveryNoShowProcedureCard(bid: bid, isSender: true),
      // Signaler l'absence (voyageur ou destinataire) : un geste attendu de
      // l'expéditeur, donc avant le voyageur et pas en bas de page.
      if (DeliveryNoShowCtaCell.shouldShow(bid))
        DeliveryNoShowCtaCell(bid: bid, isSender: true),
      if (todoTiles.isNotEmpty)
        DonyActionTileGrid(
          key: const ValueKey('todo-tiles'),
          tiles: [
            for (final tile in todoTiles) _todoTileFor(tile, openAmendment),
          ],
        ),
    ];

    return [
      if (actions.isNotEmpty)
        (
          'todo',
          BidDetailSection(title: l.bidDetailSectionTodo, children: actions),
        ),
      // Achat en ligne refusé par le voyageur : rien n'est parti chez le
      // marchand, « Trouver un autre voyageur ».
      if (ShoppingRefusedNotice.showsFor(bid))
        ('info-shopping-refused', ShoppingRefusedNotice.ofBid(bid)),
      // Carton arrivé chez le voyageur malgré l'annulation : délai pour le
      // faire récupérer, adresse masquée, conversation et signalement.
      if (ShoppingStrayNotice.shows(bid))
        ('info-shopping-stray', ShoppingStrayNotice(bid: bid)),
      // Remise bloquée par une déclaration d'absence examinée par l'équipe :
      // ni QR au footer ni au talon, la carte dit pourquoi.
      if (SenderHandoverBlockedCard.shouldShow(bid))
        ('info-handover-blocked', const SenderHandoverBlockedCard()),
      if (supplement != null && !supplementReply)
        ('info-supplement', supplement),
      if (amendment != null) ('info-amendment', amendment),
      if (reschedule != null) ('info-reschedule', reschedule),
      // Consignes de retrait : hors du hero, qui les masquait dès qu'une
      // contestation, une absence ou la livraison prenait la place.
      if (_activeStatuses.contains(bid.status) &&
          ArrivalInstructionsCard.hasText(bid.arrivalInstructions))
        (
          'info-arrival',
          ArrivalInstructionsCard(instructions: bid.arrivalInstructions!),
        ),
    ];
  }
}
