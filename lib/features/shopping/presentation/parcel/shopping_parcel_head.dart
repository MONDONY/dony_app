import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart'
    show showSenderCancelBidDialog;
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Où en est l'achat, en grand, puis une phrase : jusqu'à quand commander,
/// quand le voyageur le reçoit, quand il part, qui le retire.
///
/// Dernier jour pour commander passé : la phrase le dit, et « Annuler la
/// demande » vient dessous.
class ShoppingParcelHead extends StatelessWidget {
  const ShoppingParcelHead({super.key, required this.bid, required this.track});

  final BidModel bid;

  /// Suivi en quatre dates, nul avant la commande.
  final ShoppingTrack? track;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sentence = _sentenceOf(l, bid, track);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            _titleOf(l, bid, track),
            key: const Key('shopping-parcel-title'),
            style: tt.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: shoppingTrackColor(
                cs,
                shoppingIsDeferred(bid)
                    ? ShoppingTrackPlace.leftBehind
                    : track?.place,
              ),
            ),
          ),
        ),
        if (sentence != null) ...[
          const SizedBox(height: DonySpacing.xxs),
          Text(
            sentence,
            key: const Key('shopping-parcel-sentence'),
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
        if (_orderDayPassed(bid)) ...[
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: const Key('shopping-parcel-cancel'),
            label: l.bidDetailCancelRequestLabel,
            variant: DonyButtonVariant.secondary,
            compact: true,
            onPressed: () => showSenderCancelBidDialog(context, bid),
          ),
        ],
      ],
    );
  }
}

/// À commander, dernier jour passé : l'achat risque d'arriver trop tard.
bool _orderDayPassed(BidModel bid) {
  final day = bid.shopping?.orderBefore;
  return day != null && shoppingAwaitsOrder(bid) && shoppingOrderDayPassed(day);
}

/// Titre de la fiche : « En route vers Moussa » une fois la commande passée,
/// « À commander chez Zara » avant.
String _titleOf(AppLocalizations l, BidModel bid, ShoppingTrack? track) {
  if (track != null) return shoppingTrackTitle(l, bid, track);
  // Resté à quai sans commande : rien n'est « resté » nulle part.
  if (shoppingIsDeferred(bid)) return l.shoppingStampDeferred;
  final merchant = bid.shopping?.merchantName.trim() ?? '';
  return l.shoppingOngoingOrderTitle(
    merchant.isEmpty ? l.shoppingMerchantFallback : merchant,
  );
}

/// Phrase sous le titre, nulle quand le titre dit tout. Jamais une date
/// inventée ni une estimation dépassée.
String? _sentenceOf(AppLocalizations l, BidModel bid, ShoppingTrack? track) {
  final departs = _departs(l, bid);
  if (track == null) {
    if (shoppingIsDeferred(bid)) return l.shoppingLineDeferred;
    final day = bid.shopping?.orderBefore;
    if (day != null && _orderDayPassed(bid)) {
      return l.shoppingAddressOrderLate(shoppingEstimatedDayLabel(l, day));
    }
    final parts = [
      if (day != null && shoppingAwaitsOrder(bid))
        _sentence(l.shoppingOrderBefore(shoppingDayLabel(l, day))),
      ?departs,
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }
  final traveler = shoppingTravelerStart(l, bid);
  return switch (track.place) {
    ShoppingTrackPlace.toTraveler => _expected(l, bid) ?? departs,
    ShoppingTrackPlace.notArrived => _sentence(
      l.shoppingTrackLeavesIn(traveler, track.daysToDeparture ?? 0),
    ),
    ShoppingTrackPlace.atTraveler =>
      departs ?? l.shoppingLineReceived(traveler),
    ShoppingTrackPlace.problem => l.shoppingLineProblem(traveler),
    ShoppingTrackPlace.leftBehind =>
      bid.shopping?.state == ShoppingState.receivedDeferred
          ? l.shoppingLineReceivedDeferred(shoppingTravelerMid(l, bid))
          : l.shoppingLineDeferred,
    ShoppingTrackPlace.toCity => _pickup(l, track),
    ShoppingTrackPlace.atCity => _ready(l, bid),
    ShoppingTrackPlace.delivered => null,
  };
}

/// « Moussa part le mar. 5 janv. »
String? _departs(AppLocalizations l, BidModel bid) {
  final date = bid.departureDate;
  if (date == null) return null;
  return _sentence(
    l.shoppingParcelDeparts(
      shoppingTravelerStart(l, bid),
      shoppingDayLabel(l, date),
    ),
  );
}

/// « Moussa devrait le recevoir vers le jeu. 31 déc. », nul sans date ou une
/// fois l'estimation dépassée.
String? _expected(AppLocalizations l, BidModel bid) {
  final shopping = bid.shopping;
  final date = shopping == null ? null : shoppingExpectedArrival(shopping);
  if (date == null || shoppingOrderDayPassed(date)) return null;
  return _sentence(
    l.shoppingParcelExpected(
      shoppingTravelerStart(l, bid),
      shoppingDayLabel(l, date),
    ),
  );
}

/// « À retirer dès le mer. 6 janv. », « … après le … » sans heure d'arrivée.
String? _pickup(AppLocalizations l, ShoppingTrack track) {
  final line = track.lines.last;
  final date = line.date;
  if (date == null) return null;
  final day = shoppingDayLabel(l, date);
  return switch (line.kind) {
    ShoppingTrackDateKind.from => _sentence(l.shoppingParcelPickupFrom(day)),
    ShoppingTrackDateKind.after => _sentence(l.shoppingParcelPickupAfter(day)),
    _ => null,
  };
}

/// « Fatou peut le retirer avec son code. », nul tant que ce code est bloqué ou
/// expiré : la carte du code le dit.
String? _ready(AppLocalizations l, BidModel bid) {
  if (bid.needsNewPickupCode) return null;
  if (bid.recipientIsSender) return l.shoppingParcelReadyYou;
  final first = firstNameOf(bid.recipientName);
  return first.isEmpty ? null : l.shoppingParcelReady(first);
}

/// [text] avec son point final : un mois abrégé (« déc. ») le porte déjà.
String _sentence(String text) => text.endsWith('.') ? text : '$text.';
