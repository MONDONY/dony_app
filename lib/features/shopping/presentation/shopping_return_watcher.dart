import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Prévient quand un écran redevient celui du dessus, après un ou plusieurs
/// écrans ouverts par-dessus lui.
///
/// Attendre la fin d'un `push` ne suffit pas : go_router ne la signale jamais
/// quand l'écran ouvert est remplacé (`pushReplacement` de « Ma liste »
/// du site, autre boutique) ou que la pile est refaite (`go`). Ce suivi
/// regarde la pile elle-même, jusque dans l'onglet affiché : changer d'onglet
/// compte comme ouvrir un écran.
///
/// Tenu par un `State` : [attach] dans `didChangeDependencies`, [dispose]
/// dans `dispose`. Une feuille du bas n'est pas un écran : l'ouvrir ou la
/// fermer ne prévient pas.
class ShoppingReturnWatcher {
  ShoppingReturnWatcher({required this.onReturn});

  /// L'écran est de nouveau au-dessus. Appelé pendant la notification du
  /// routeur : ne pas y reconstruire de widget directement.
  final VoidCallback onReturn;

  GoRouterDelegate? _routes;

  /// Clé de la page de l'écran dans la pile.
  LocalKey? _page;

  bool _onTop = true;

  /// L'écran est celui du dessus. Vrai aussi sans routeur ([attach]).
  bool get onTop => _onTop;

  /// Suit la pile du routeur de [context], pour la page qui le porte. Sans
  /// GoRouter, ou hors d'une de ses pages : rien à suivre.
  void attach(BuildContext context) {
    final settings = ModalRoute.settingsOf(context);
    final page = settings is Page<Object?> ? settings.key : null;
    final routes = page == null
        ? null
        : GoRouter.maybeOf(context)?.routerDelegate;
    _page = page;
    if (!identical(routes, _routes)) {
      _routes?.removeListener(_onRouteChange);
      _routes = routes?..addListener(_onRouteChange);
    }
    _onTop = _isOnTop();
  }

  void dispose() {
    _routes?.removeListener(_onRouteChange);
    _routes = null;
  }

  bool _isOnTop() {
    final routes = _routes;
    if (routes == null) return true;
    return routes.currentConfiguration.lastOrNull?.pageKey == _page;
  }

  void _onRouteChange() {
    final onTop = _isOnTop();
    if (onTop == _onTop) return;
    _onTop = onTop;
    if (onTop) onReturn();
  }
}
