import 'dart:async';

import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/core/design/widgets/dony_replay_mask.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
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

/// Fenêtre bloquante des confirmations, posée dans le `builder` de
/// `MaterialApp.router` comme `MaintenanceGate` : elle recouvre l'app sans la
/// démonter, et l'app reprend là où elle était une fois la réponse donnée.
class PendingConfirmationGate extends StatelessWidget {
  const PendingConfirmationGate({
    super.key,
    required this.bloc,
    required this.routing,
    required this.child,
    this.host,
  });

  final PendingConfirmationBloc bloc;
  final GateRouting routing;
  final Widget child;

  /// Contenu de la fenêtre (par défaut [PendingConfirmationHost]).
  final Widget Function(BuildContext context, GateRouting routing)? host;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PendingConfirmationBloc>.value(
      value: bloc,
      child: ListenableBuilder(
        listenable: routing.changes,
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
                  window: (host ?? _defaultHost)(context, routing),
                  child: child,
                );
              },
            ),
      ),
    );
  }

  static Widget _defaultHost(BuildContext context, GateRouting routing) =>
      PendingConfirmationHost(routing: routing);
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
