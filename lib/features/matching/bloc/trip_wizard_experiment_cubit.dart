import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Flag PostHog multivarié du test A/B « Publier un trajet en étapes »
/// (variantes `control` et `test`).
const kTripWizardFlag = 'creation-trajet-etapes';

/// Groupe du test A/B du parcours de création de trajet.
class TripWizardExperimentState extends Equatable {
  const TripWizardExperimentState({this.useWizard = false});

  /// `true` pour la variante `test` : `/trips/create` ouvre le parcours en
  /// neuf écrans (`CreateTripWizardScreen`). Sinon (variante `control`, groupe
  /// inconnu, mesure inactive) : le formulaire actuel.
  final bool useWizard;

  @override
  List<Object?> get props => [useWizard];
}

/// Groupe du test A/B de la création de trajet, sur le modèle de
/// `HomeExperienceCubit`.
///
/// **Le flag PostHog prime** : [load] le relit à chaque session, et un
/// changement fait dans PostHog s'applique au lancement suivant (arrêt
/// d'urgence : passer le flag à 100 % `control`).
///
/// **Gel à la première ouverture.** Le flag est lu à la connexion, alors que
/// l'identification PostHog part en parallèle : la première réponse peut
/// être celle du visiteur anonyme (avec un déploiement en pourcentage, une
/// autre variante). Tant que le groupe n'est pas gelé, il est donc relu à
/// chaque rechargement des flags ([FeatureFlagsService.reloaded], émis après
/// l'identification). Le routeur appelle [freeze] à la première ouverture de
/// `/trips/create` (création simple) : la variante lue alors est gardée pour
/// toute la session, écrite dans Hive et mesurée. Sans réponse du flag à ce
/// moment, rien n'est gelé : l'ouverture suit le secours, et le gel attend
/// l'ouverture suivante.
///
/// **Secours.** La variante gelée est gardée dans Hive (`user_prefs`, vidé à
/// la déconnexion) et appliquée au début de [load], avant la réponse du flag :
/// le routeur lit l'état de façon synchrone. Sans variante ni secours :
/// `control`.
///
/// **Mesure.** `trip_wizard_variant_assigned {variant}` est émis une fois par
/// gel, avec la variante gelée (jamais pour le secours Hive).
///
/// **Déconnexion.** [reset] oublie le groupe du compte précédent.
class TripWizardExperimentCubit extends Cubit<TripWizardExperimentState> {
  TripWizardExperimentCubit(
    this._flags,
    this._hive, {
    AnalyticsService? analytics,
  }) : _analytics = analytics,
       super(const TripWizardExperimentState()) {
    _reloadSub = _flags.reloaded.listen((_) {
      if (!_frozen) unawaited(load());
    });
  }

  final FeatureFlagsService _flags;
  final HiveService _hive;
  final AnalyticsService? _analytics;
  StreamSubscription<void>? _reloadSub;

  /// Dernière variante répondue par le flag pendant cette session.
  String? _fromFlag;
  bool _frozen = false;
  Future<void>? _pending;

  /// `true` une fois le flag lu pendant cette session.
  bool get isResolved => _fromFlag != null;

  /// `true` une fois la variante gelée pour la session ([freeze]).
  bool get isFrozen => _frozen;

  /// Applique le secours Hive (tant que le flag n'a pas répondu) puis lit le
  /// flag. Sans effet une fois gelé ; deux appels simultanés partagent la
  /// même lecture.
  Future<void> load() {
    if (_frozen) return Future.value();
    return _pending ??= _load().whenComplete(() => _pending = null);
  }

  Future<void> _load() async {
    if (_fromFlag == null) {
      final cached = _parse(
        _hive.userPrefs.get(HiveService.kTripWizardExperiment),
      );
      if (cached != null) _emit(cached);
    }

    final fromFlag = _parse(await _flags.variant(kTripWizardFlag));
    if (fromFlag == null || _frozen || isClosed) return;
    _fromFlag = fromFlag;
    _emit(fromFlag);
  }

  /// Première ouverture de `/trips/create` : gèle pour la session la variante
  /// lue (écrite dans Hive, mesurée une fois) et rend `useWizard`. Sans
  /// réponse du flag, ne gèle rien et rend l'état courant (secours ou
  /// `control`).
  bool freeze() {
    final variant = _fromFlag;
    if (_frozen || variant == null) return state.useWizard;
    _frozen = true;
    final prefs = _hive.userPrefs;
    if (prefs.get(HiveService.kTripWizardExperiment) != variant) {
      unawaited(prefs.put(HiveService.kTripWizardExperiment, variant));
    }
    final analytics = _analytics;
    if (analytics != null) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.tripWizardVariantAssigned,
          properties: {'variant': variant},
        ),
      );
    }
    return state.useWizard;
  }

  /// Déconnexion ou changement de compte : le groupe du compte précédent est
  /// oublié (Hive compris), retour à `control` jusqu'à la prochaine lecture.
  Future<void> reset() async {
    _frozen = false;
    _fromFlag = null;
    await _hive.userPrefs.delete(HiveService.kTripWizardExperiment);
    _emit('control');
  }

  @override
  Future<void> close() async {
    await _reloadSub?.cancel();
    return super.close();
  }

  void _emit(String variant) {
    if (!isClosed) {
      emit(TripWizardExperimentState(useWizard: variant == 'test'));
    }
  }

  static String? _parse(Object? raw) =>
      raw == 'control' || raw == 'test' ? raw as String : null;
}
