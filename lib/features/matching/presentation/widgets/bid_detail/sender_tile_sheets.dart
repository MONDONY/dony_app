import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_tracking_card_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/amendment_entry.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/bid_details_content.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/colis_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/live_bid.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_locations_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/prevenir_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tiles.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/todo_tile_views.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/tracking_actions.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_tracking_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ouvre le bottom sheet de [tile] pour [bid] (grille « Votre envoi » de la
/// fiche colis, vue expéditeur) et compte l'ouverture.
///
/// Le sheet s'ouvre sur le navigateur racine : les BLoCs de l'écran n'y sont
/// pas visibles. Les cartes posées dans les sheets ne lisent que le `BidBloc`
/// (rechargement du colis après un changement de destinataire), reposé ici
/// par `BlocProvider.value` quand l'écran le fournit. Le suivi du voyageur et
/// la frise créent leurs propres BLoCs.
///
/// Les boutons qui ouvrent autre chose (frise, modification du colis)
/// ferment d'abord le sheet, puis agissent avec le [context] de l'écran.
///
/// [source] : `tile` pour la grille, `footer` quand le bouton du bas « Envoyer
/// le code à … » ou « Renvoyer le code à … » ouvre le sheet `prevenir`,
/// `modal` quand c'est un bouton d'un modal d'étape du colis, `line` pour une
/// ligne de la fiche d'un achat en ligne, `menu` pour son menu ⋮.
Future<void> openSenderTileSheet(
  BuildContext context,
  BidModel bid,
  SenderTile tile, {
  String source = 'tile',
}) {
  final l = context.l10n;
  // `source` comme les tuiles « À traiter » (`openSenderTodoSheet`).
  logBidDetailTileOpened(tile: tile.name, role: 'sender', source: source);

  final bidBloc = maybeRead<BidBloc>(context);

  final title = switch (tile) {
    SenderTile.prevenir => l.recipientNotifyTitle(
      PrevenirDestinataire.displayName(l, bid),
    ),
    SenderTile.suivi => l.senderTileSuivi,
    SenderTile.lieux => l.senderTileLieux,
    SenderTile.colis => l.senderTileColis,
    SenderTile.details => l.bidDetailMoreDetails,
  };

  // Contenu et bouton du bas lisent le colis courant : le sheet reste ouvert
  // pendant les rechargements de l'écran (relevé périodique, changement de
  // destinataire fait depuis le sheet Colis).
  final live = bidBloc != null;
  final stickyBottom = _stickyBottomFor(tile, l, context, bid, live: live);

  final screenBidBloc = bidBloc;
  return DonyBottomSheet.show<void>(
    context,
    title: title,
    analyticsName: 'bid-detail/${tile.name}',
    wrapper: screenBidBloc == null
        ? null
        : (content) =>
              BlocProvider<BidBloc>.value(value: screenBidBloc, child: content),
    stickyBottom: stickyBottom,
    child: LiveBid(
      bid: bid,
      live: live,
      builder: (_, current) => switch (tile) {
        SenderTile.prevenir => PrevenirDestinataireBody(bid: current),
        SenderTile.suivi => _SuiviContent(bid: current),
        SenderTile.lieux => _LieuxContent(bid: current),
        SenderTile.colis => ColisDestinataireCard(bid: current, framed: false),
        SenderTile.details => BidDetailsContent(bid: current),
      },
    ),
  );
}

/// Bouton du bas du sheet de [tile], `null` quand la tuile n'en a pas. La
/// présence du pied est décidée à l'ouverture (colis : modification autorisée
/// pour [bid]) ; le bouton lui-même suit le colis courant.
Widget? _stickyBottomFor(
  SenderTile tile,
  AppLocalizations l,
  BuildContext screenContext,
  BidModel bid, {
  required bool live,
}) {
  Widget liveBid(Widget Function(BuildContext, BidModel) builder) =>
      LiveBid(bid: bid, live: live, builder: builder);

  return switch (tile) {
    SenderTile.prevenir => liveBid(
      (sheetContext, current) => DonyButton(
        label: PrevenirDestinataire.buttonLabel(l, current),
        iconAsset: 'message-circle',
        onPressed: () => PrevenirDestinataire.notify(sheetContext, current),
      ),
    ),
    SenderTile.suivi => liveBid(
      (sheetContext, current) => DonyButton(
        label: l.travelerTrackingOpenTimeline,
        variant: DonyButtonVariant.secondary,
        onPressed: () => closeTileSheetThen(sheetContext, screenContext, () {
          _logTimelineOpened(current);
          openSenderTrackingTimeline(screenContext, current);
        }),
      ),
    ),
    SenderTile.colis =>
      AmendmentEntry.shouldShow(bid)
          ? liveBid(
              (sheetContext, current) => AmendmentEntry.shouldShow(current)
                  ? DonyButton(
                      label: l.amendmentEntryButton,
                      iconAsset: 'plus',
                      variant: DonyButtonVariant.secondary,
                      onPressed: () => closeTileSheetThen(
                        sheetContext,
                        screenContext,
                        () => unawaited(
                          AmendmentEntry.open(screenContext, current),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            )
          : null,
    SenderTile.lieux || SenderTile.details => null,
  };
}

/// Ferme le sheet, puis lance [action] si l'écran est toujours là. Sert aussi
/// aux sheets des tuiles « À traiter » (`openSenderTodoSheet`).
void closeTileSheetThen(
  BuildContext sheetContext,
  BuildContext screenContext,
  VoidCallback action,
) {
  Navigator.of(sheetContext).pop();
  if (screenContext.mounted) action();
}

/// Ouverture de la frise depuis le sheet Suivi : `traveler_tracking_timeline_opened`
/// avec le `status` de la carte de suivi. Sans carte de suivi, il n'y a pas de
/// statut à mesurer : seule la frise s'ouvre.
void _logTimelineOpened(BidModel bid) {
  final tracking = bid.travelerTracking;
  if (tracking == null || !TravelerTrackingCard.shouldShow(bid)) return;
  unawaited(
    getItSafe<AnalyticsService>()?.logEvent(
      AnalyticsEvents.travelerTrackingTimelineOpened,
      properties: {
        'status': TravelerTrackingCardCubit.statusName(tracking.status),
      },
    ),
  );
}

/// Résumé d'état complet du colis (`SenderHeroCard.statusLine`), en tête des
/// sheets Suivi et Lieux : la tuile n'en montre que deux lignes. Rien à
/// afficher quand le colis n'a pas de résumé.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) {
    final line = SenderHeroCard.statusLine(context, bid);
    if (line == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.base),
      child: Text(
        line,
        key: const Key('sender-tile-status-line'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Contenu du sheet Lieux : le résumé d'état, puis la carte et les adresses.
class _LieuxContent extends StatelessWidget {
  const _LieuxContent({required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _StatusLine(bid: bid),
      _RoundedMiniMap(child: ParcelLocationsCard(bid: bid)),
      if (ParcelLocationsCard.hasStore(bid)) const _StorePlacesNote(),
    ],
  );
}

/// Note sous les magasins (maquette 8) : pourquoi les horaires et le
/// téléphone du magasin sont montrés à l'expéditeur.
class _StorePlacesNote extends StatelessWidget {
  const _StorePlacesNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      DonySpacing.xs,
      DonySpacing.base,
      DonySpacing.xs,
      0,
    ),
    child: Text(
      context.l10n.storePlacesPrivateNote,
      key: const Key('store-places-note'),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.5,
      ),
    ),
  );
}

/// Contenu du sheet Suivi : le résumé d'état, où en est le voyageur, puis les
/// lieux.
class _SuiviContent extends StatelessWidget {
  const _SuiviContent({required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) {
    final showTracking = TravelerTrackingCard.shouldShow(bid);
    // Quand la tuile Lieux existe (elle porte les magasins) et que la carte de
    // suivi s'affiche, on ne répète pas les lieux ici. Sans tuile Lieux (colis
    // livré) ou sans carte de suivi, ils restent pour ne rien perdre.
    final showLocations =
        ParcelLocationsCard.shouldShow(bid) &&
        !(showTracking && senderTilesFor(bid).contains(SenderTile.lieux));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusLine(bid: bid),
        if (showTracking)
          TravelerTrackingCard(
            tracking: bid.travelerTracking!,
            bidId: bid.id,
            bidStatus: bid.status,
            departureCity: bid.departureCity,
            arrivalCity: bid.arrivalCity,
          ),
        if (showTracking && showLocations)
          const SizedBox(height: DonySpacing.base),
        if (showLocations)
          _RoundedMiniMap(child: ParcelLocationsCard(bid: bid)),
      ],
    );
  }
}

/// Arrondit les coins de la mini-carte des lieux : sans cadre, la carte ne
/// découpe plus son contenu.
class _RoundedMiniMap extends StatelessWidget {
  const _RoundedMiniMap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(DonyRadius.card),
    child: child,
  );
}
