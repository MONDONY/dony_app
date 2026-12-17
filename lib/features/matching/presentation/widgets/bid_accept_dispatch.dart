import 'dart:async';

import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/commission_allocation_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/trip_capacity_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ce que le voyageur doit voir avant d'accepter [bid], dans l'ordre :
/// l'accord de réception d'un achat en ligne ([ensureBidShoppingConsent]),
/// l'augmentation de la capacité du trajet quand la demande pèse plus que les
/// kilos restants ([ensureTripCapacity]), puis la répartition de la commission d'un colis payé en espèces
/// ([confirmCashCommissionAllocation]). `false` : une feuille a été fermée,
/// rien ne doit partir.
///
/// Point commun des quatre « Accepter » (fiche, demandes, « À traiter »,
/// écran du trajet), à appeler AVANT de marquer la demande en cours : une
/// feuille fermée ne laisse ainsi aucun indicateur tourner. Colis ordinaire
/// non payé en espèces : `true` tout de suite.
Future<bool> confirmBidAccept(BuildContext context, BidModel bid) async {
  if (!await ensureBidShoppingConsent(context, bid)) return false;
  if (!context.mounted) return false;
  if (!await ensureTripCapacity(context, bid)) return false;
  if (!context.mounted) return false;
  return confirmCashCommissionAllocation(context, bid);
}

/// Dispatche l'acceptation d'un [bid] côté voyageur vers le bon bloc selon
/// le mode de paiement.
///
/// Le cash passe par [BidAcceptanceBloc] (flux commission), tandis que le
/// mobile money et la carte (Stripe) passent tous deux par [BidBloc], avec
/// un event dédié pour le mobile money (aucune interaction Stripe requise
/// côté voyageur, contrairement à la carte).
///
/// Factorisé depuis trois sites identiques (`pending_bids_screen.dart`,
/// `demandes_screen.dart`, `bid_detail_action_bars.dart`) — chaque site garde
/// son propre effet de bord (indicateur de traitement, etc.) autour de cet
/// appel, seul le choix de branche est partagé. Chaque site passe d'abord
/// par [confirmBidAccept].
///
/// Les blocs sont ceux de [context], sauf [bids] et [acceptance] passés
/// explicitement : l'écran du trajet répond aux demandes sur ses propres
/// instances, sans toucher au `BidBloc` qui porte la liste de ses colis.
///
/// Course sur un achat en ligne : si le back répond 422
/// `shopping-reception-consent-required` (accord absent de son côté, ou
/// modèle qui ignorait l'achat en ligne), la feuille d'accord se rouvre
/// ([reopenShoppingConsentOnRefusal]) ; le voyageur accepte ensuite de
/// nouveau.
void dispatchBidAccept(
  BuildContext context,
  BidModel bid, {
  BidBloc? bids,
  BidAcceptanceBloc? acceptance,
}) {
  Future<bool> reopen() => ensureBidShoppingConsent(context, bid, force: true);
  if (bid.paymentMethod == BidPaymentMethod.cash) {
    final bloc = acceptance ?? context.read<BidAcceptanceBloc>();
    unawaited(
      reopenShoppingConsentOnRefusal<acs.BidAcceptanceState>(
        context,
        bloc.stream,
        isOutcome: (s) =>
            s is acs.BidAccepted ||
            s is acs.BidWalletInsufficient ||
            (s is acs.BidFailed && (s.bidId == null || s.bidId == bid.id)),
        errorOf: (s) => s is acs.BidFailed ? s.error : null,
        reopen: reopen,
      ),
    );
    bloc.add(ace.BidAcceptRequested(bid.id));
    return;
  }
  final bloc = bids ?? context.read<BidBloc>();
  unawaited(
    reopenShoppingConsentOnRefusal<BidState>(
      context,
      bloc.stream,
      isOutcome: (s) => s is BidAccepted || s is BidError,
      errorOf: (s) => s is BidError ? s.error : null,
      reopen: reopen,
    ),
  );
  bloc.add(
    bid.paymentMethod == BidPaymentMethod.mobileMoney
        ? BidAcceptMobileMoneyRequested(bid.id)
        : BidAcceptRequested(bid.id),
  );
}
