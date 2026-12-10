import 'dart:async';

import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/core/design/widgets/dony_replay_mask.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/ratings/presentation/open_rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ce que la fenêtre lit et fait du routeur, injectable en test.
class GateRouting {
  const GateRouting({
    required this.topLocation,
    required this.changes,
    required this.push,
    required this.go,
  });

  factory GateRouting.forRouter(GoRouter router) => GateRouting(
    topLocation: () => topRouteLocation(router),
    changes: router.routerDelegate,
    push: (location, {extra}) =>
        unawaited(router.push<Object?>(location, extra: extra)),
    go: router.go,
  );

  /// Écran au sommet de la pile, écrans poussés compris.
  final String Function() topLocation;

  /// Notifie chaque changement d'écran.
  final Listenable changes;
  final void Function(String location, {Object? extra}) push;
  final void Function(String location) go;
}

/// Sorties de la fenêtre : tant que l'une d'elles est à l'écran, la fenêtre
/// s'efface, puis revient au retour.
bool isPendingGateExitLocation(String location) =>
    location == '/messages' ||
    location.startsWith('/messages/') ||
    location.startsWith('/conversations/') ||
    location.startsWith('/chat/') ||
    location == '/support' ||
    location.startsWith('/support/') ||
    location.startsWith('/calls/');

/// La fenêtre recouvre l'app : une confirmation attend, et l'écran du dessus
/// n'est ni une porte (verrou PIN, connexion, onboarding, mise à jour forcée,
/// dont le contournement serait une faille) ni une sortie.
bool shouldShowPendingGate(
  PendingConfirmationState state,
  String topLocation,
) =>
    state.blocking &&
    !isDeepLinkGateLocation(topLocation) &&
    !isPendingGateExitLocation(topLocation);

/// Relaie les changements d'écran du routeur hors de la construction en cours.
///
/// La fenêtre enveloppe le `child` du `builder` de `MaterialApp.router`,
/// c'est-à-dire le `Router` lui-même. À son premier montage (démarrage à
/// froid), le routeur pose l'écran initial et `GoRouterDelegate` notifie
/// SYNCHRONEMENT, en pleine construction : un `ListenableBuilder` ancêtre
/// marqué à ce moment lève « setState() or markNeedsBuild() called during
/// build » (FLUTTER-1H5) et la fenêtre manque l'écran initial. Le relais
/// renvoie la notification dans une microtâche, une seule pour une rafale :
/// après la construction, avant l'image suivante.
class DeferredRouteChanges extends ChangeNotifier {
  DeferredRouteChanges(this._source) {
    _source.addListener(_onSourceChanged);
  }

  final Listenable _source;
  bool _scheduled = false;
  bool _disposed = false;

  void _onSourceChanged() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _source.removeListener(_onSourceChanged);
    super.dispose();
  }
}

/// Fenêtre bloquante des confirmations, posée dans le `builder` de
/// `MaterialApp.router` comme `MaintenanceGate` : elle recouvre l'app sans la
/// démonter, et l'app reprend là où elle était une fois la réponse donnée.
class PendingConfirmationGate extends StatefulWidget {
  const PendingConfirmationGate({
    super.key,
    required this.bloc,
    required this.routing,
    required this.child,
    this.host,
    this.onDeliveryReceived,
  });

  final PendingConfirmationBloc bloc;
  final GateRouting routing;
  final Widget child;

  /// « Reçu » de l'écran 7 confirmé, fenêtre vide : ouvre la file des avis
  /// placée sur le colis (par défaut [openRatingQueueAfterReceived]).
  final void Function(String bidId, GateRouting routing)? onDeliveryReceived;

  /// Contenu de la fenêtre (par défaut [PendingConfirmationHost]).
  final Widget Function(BuildContext context, GateRouting routing)? host;

  @override
  State<PendingConfirmationGate> createState() =>
      _PendingConfirmationGateState();

  static Widget _defaultHost(BuildContext context, GateRouting routing) =>
      PendingConfirmationHost(routing: routing);

  static void _defaultDeliveryReceived(String bidId, GateRouting routing) =>
      unawaited(openRatingQueueAfterReceived(routing.push, bidId));
}

class _PendingConfirmationGateState extends State<PendingConfirmationGate> {
  late DeferredRouteChanges _routeChanges = _watchRoutes(
    widget.routing.changes,
  );

  /// Colis pour lequel la file des avis vient d'être ouverte : l'oubli par le
  /// bloc arrive après, une relecture entre-temps ne la rouvre pas.
  String? _ratingOpenedFor;

  DeferredRouteChanges _watchRoutes(Listenable source) =>
      DeferredRouteChanges(source)..addListener(_onRouteChanged);

  void _onRouteChanged() => _maybeOpenRatingQueue(widget.bloc.state);

  /// La file des avis s'ouvre après « Reçu » seulement quand plus rien ne
  /// bloque (une route poussée sous la fenêtre resterait cachée) et hors des
  /// écrans-portes ; sinon elle attend le prochain changement.
  void _maybeOpenRatingQueue(PendingConfirmationState state) {
    final bidId = state.receivedBidId;
    if (bidId == null) {
      _ratingOpenedFor = null;
      return;
    }
    if (state.blocking || bidId == _ratingOpenedFor) return;
    if (isDeepLinkGateLocation(widget.routing.topLocation())) return;
    _ratingOpenedFor = bidId;
    widget.bloc.add(const PendingRatingPromptConsumed());
    (widget.onDeliveryReceived ??
        PendingConfirmationGate._defaultDeliveryReceived)(
      bidId,
      widget.routing,
    );
  }

  @override
  void didUpdateWidget(PendingConfirmationGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.routing.changes, widget.routing.changes)) {
      _routeChanges.dispose();
      _routeChanges = _watchRoutes(widget.routing.changes);
    }
  }

  @override
  void dispose() {
    _routeChanges.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = widget.bloc;
    final routing = widget.routing;
    return BlocProvider<PendingConfirmationBloc>.value(
      value: bloc,
      child: BlocListener<PendingConfirmationBloc, PendingConfirmationState>(
        bloc: bloc,
        listenWhen: (a, b) =>
            a.receivedBidId != b.receivedBidId || a.blocking != b.blocking,
        listener: (_, state) => _maybeOpenRatingQueue(state),
        child: ListenableBuilder(
          listenable: _routeChanges,
          builder: (context, _) =>
              BlocBuilder<PendingConfirmationBloc, PendingConfirmationState>(
                bloc: bloc,
                builder: (context, state) {
                  final visible = shouldShowPendingGate(
                    state,
                    routing.topLocation(),
                  );
                  return _GateLayers(
                    visible: visible,
                    window:
                        (widget.host ?? PendingConfirmationGate._defaultHost)(
                          context,
                          routing,
                        ),
                    child: widget.child,
                  );
                },
              ),
        ),
      ),
    );
  }
}

/// L'app gelée dessous, la fenêtre au-dessus. Ferme le clavier quand la
/// fenêtre apparaît : un champ resté actif dessous garderait le clavier
/// par-dessus.
class _GateLayers extends StatefulWidget {
  const _GateLayers({
    required this.visible,
    required this.window,
    required this.child,
  });

  final bool visible;
  final Widget window;
  final Widget child;

  @override
  State<_GateLayers> createState() => _GateLayersState();
}

class _GateLayersState extends State<_GateLayers> {
  @override
  void initState() {
    super.initState();
    if (widget.visible) _unfocus();
  }

  @override
  void didUpdateWidget(_GateLayers oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) _unfocus();
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  @override
  Widget build(BuildContext context) {
    final visible = widget.visible;
    return Stack(
      fit: StackFit.expand,
      children: [
        TickerMode(
          enabled: !visible,
          child: ExcludeSemantics(
            excluding: visible,
            child: IgnorePointer(ignoring: visible, child: widget.child),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          reverseDuration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: visible
              ? DonyReplayMask(
                  key: const ValueKey('pending-gate'),
                  // Hors du routeur : un navigateur à une seule page donne
                  // aux écrans de la fenêtre leur Overlay (dialogues,
                  // champs), sans route GoRouter.
                  child: HeroControllerScope.none(
                    child: Navigator(
                      pages: [
                        MaterialPage<void>(
                          key: const ValueKey('pending-gate'),
                          child: widget.window,
                        ),
                      ],
                      onDidRemovePage: (_) {},
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
