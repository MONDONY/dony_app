import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Relit en silence les compteurs du point de l'onglet Activités et de ses
/// tuiles « Demandes reçues » et « Discussions de prix » : demandes reçues
/// (`TravelerBidsBloc`) et négociations actives, sur une demande d'envoi
/// (`NegotiationListBloc`) comme sur le prix d'un trajet
/// (`BidNegotiationListBloc`, commandes en ligne comprises). Ce sont les
/// mêmes singletons que ceux du hub : ses deux tuiles suivent sans squelette.
///
/// Les notifications non lues n'en font pas partie : elles alimentent la
/// cloche de l'Accueil, relue de son côté. Les deux premiers blocs sont lus
/// dans [context] (fournis par l'app), le troisième dans GetIt, ignoré s'il
/// n'est pas enregistré.
void loadActivityIndicators(BuildContext context) {
  context.read<TravelerBidsBloc>().add(
    const TravelerBidsRequested(force: true),
  );
  context.read<NegotiationListBloc>().add(
    const NegotiationListRefreshRequested(),
  );
  if (getIt.isRegistered<BidNegotiationListBloc>()) {
    getIt<BidNegotiationListBloc>().add(
      const BidNegotiationListRefreshRequested(),
    );
  }
}

/// Relit ces compteurs ([loadActivityIndicators]) à chaque vrai retour
/// d'arrière-plan : l'app a été masquée (`hidden`) puis revient au premier
/// plan. Jamais après Face ID, la feuille Stripe ou le centre de
/// notifications, qui ne passent que par `inactive`. Une discussion a pu
/// avancer pendant l'absence sans push reçue application ouverte (recette du
/// 15/12, E2). Rien pour un visiteur sans compte.
///
/// Posé par `MainShell` autour de l'app ; le toucher de l'onglet Activités
/// garde, lui, sa relecture complète du hub (`EnvoisRefreshNotifier`).
class ActivityIndicatorsResumeReload extends StatefulWidget {
  const ActivityIndicatorsResumeReload({super.key, required this.child});

  final Widget child;

  @override
  State<ActivityIndicatorsResumeReload> createState() =>
      _ActivityIndicatorsResumeReloadState();
}

class _ActivityIndicatorsResumeReloadState
    extends State<ActivityIndicatorsResumeReload> {
  late final AppLifecycleListener _lifecycle;

  /// L'app est passée par `hidden` depuis le dernier premier plan.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _wasHidden = true,
      onResume: _onResume,
    );
  }

  void _onResume() {
    final wasHidden = _wasHidden;
    _wasHidden = false;
    if (!wasHidden || !mounted) return;
    if (!getIt<FirebaseSessionProbe>().hasRealSession) return;
    loadActivityIndicators(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
