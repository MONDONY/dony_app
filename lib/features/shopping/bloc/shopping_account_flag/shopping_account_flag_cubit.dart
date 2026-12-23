import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Flag PostHog (interrupteur) qui choisit les comptes qui voient le Shopping,
/// éteint par défaut. Ciblé dans PostHog sur le `distinct_id` (UID Firebase
/// du compte) ou sur une cohorte. Le back reste l'interrupteur global
/// (`GET /config/shopping-enabled`) : le Shopping n'est visible que si les
/// deux sont allumés ([shoppingVisible]).
const kShoppingAccountFlag = 'shopping-achat-en-ligne';

/// `true` quand le drapeau [kShoppingAccountFlag] est vrai pour le compte
/// courant. Chaque valeur est recopiée dans [setShoppingAccountFlag], que
/// lisent de façon synchrone le routeur et la tuile de l'accueil.
///
/// Même modèle que le groupe du nouvel accueil (`HomeExperienceCubit`) :
/// - lu par [FeatureFlagsService.enabled] : sans mesure active (consentement
///   analytics refusé ou pas encore donné, build sans clé PostHog), flag
///   inconnu, éteint ou en erreur, la valeur est fausse et le Shopping reste
///   caché ; trop lent, il est caché puis apparaît dès que la réponse
///   arrive ;
/// - valeur gardée pour la session (singleton GetIt), relue à chaque
///   rechargement des flags ([FeatureFlagsService.reloaded], rappel
///   `onFeatureFlags` après l'identification) : la valeur lue pour un
///   visiteur anonyme n'est jamais figée, et un compte retiré de la liste
///   perd le Shopping au rechargement suivant ;
/// - relue aussi à chaque changement de consentement analytics
///   ([consentChanges]) : un accord donné dans les Réglages s'applique sans
///   relancer l'app ;
/// - remise à zéro à la déconnexion et au changement de compte ([reset],
///   appelé par `app.dart` sous `AccountResetGuard`), chargée à la connexion
///   ([load], `AuthAuthenticated`).
///
/// Une réponse arrivée après une lecture plus récente ou après [reset] est
/// ignorée : la valeur d'un compte ne passe jamais au suivant.
class ShoppingAccountFlagCubit extends Cubit<bool> {
  ShoppingAccountFlagCubit(this._flags, {Stream<void>? consentChanges})
    : super(false) {
    _subs = [
      _flags.reloaded.listen((_) => unawaited(load())),
      if (consentChanges != null)
        consentChanges.listen((_) => unawaited(load())),
    ];
  }

  final FeatureFlagsService _flags;
  late final List<StreamSubscription<void>> _subs;

  /// Numéro de la dernière lecture demandée (ou de la dernière remise à
  /// zéro) : seule sa réponse compte.
  int _ticket = 0;

  /// Lit le flag pour le compte courant.
  Future<void> load() async {
    final ticket = ++_ticket;
    void apply(bool on) {
      if (isClosed || ticket != _ticket) return;
      _apply(on);
    }

    apply(await _flags.enabled(kShoppingAccountFlag, onLate: apply));
  }

  /// Déconnexion ou changement de compte : le Shopping redevient invisible
  /// jusqu'à la lecture du compte suivant. Une lecture en cours est oubliée.
  void reset() {
    _ticket++;
    if (!isClosed) _apply(false);
  }

  void _apply(bool on) {
    setShoppingAccountFlag(on);
    emit(on);
  }

  @override
  Future<void> close() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    return super.close();
  }
}
