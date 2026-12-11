import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Flag PostHog multivarié du test A/B « Publier un trajet en étapes »
/// (variantes `control` et `test`).
const kTripWizardFlag = 'creation-trajet-etapes';

/// Groupe du test A/B du parcours de création de trajet.
class TripWizardExperimentState extends Equatable {
  const TripWizardExperimentState({this.useWizard = false});

  /// `true` pour la variante `test` : `/trips/create` ouvre le parcours en
  /// six écrans (`CreateTripWizardScreen`). Sinon (variante `control`, groupe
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
/// La dernière variante reçue est gardée dans Hive (`user_prefs`, vidé à la
/// déconnexion) et appliquée dès le début de [load], avant la réponse du
/// flag : le routeur lit l'état de façon synchrone, il faut donc qu'une valeur
/// existe à la première ouverture. Sans variante ni secours : `control`.
///
/// **Connexion après l'ouverture.** Lu avant la connexion, le flag l'est pour
/// un visiteur anonyme, hors de tout groupe ciblé : tant qu'il n'est pas
/// résolu, il est relu à chaque rechargement des flags
/// ([FeatureFlagsService.reloaded]).
///
/// **Mesure.** `trip_wizard_variant_assigned {variant}` est émis une fois par
/// session, quand le flag répond (pas pour le secours Hive).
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
      if (!_resolved) unawaited(load());
    });
  }

  final FeatureFlagsService _flags;
  final HiveService _hive;
  final AnalyticsService? _analytics;
  StreamSubscription<void>? _reloadSub;

  bool _resolved = false;
  Future<void>? _pending;

  /// `true` une fois le flag lu pendant cette session.
  bool get isResolved => _resolved;

  /// Applique le secours Hive puis lit le flag. Sans effet une fois lu ;
  /// deux appels simultanés partagent la même lecture.
  Future<void> load() {
    if (_resolved) return Future.value();
    return _pending ??= _load().whenComplete(() => _pending = null);
  }

  Future<void> _load() async {
    final prefs = _hive.userPrefs;
    final cached = _parse(prefs.get(HiveService.kTripWizardExperiment));
    if (cached != null) _emit(cached);

    final fromFlag = _parse(await _flags.variant(kTripWizardFlag));
    if (fromFlag == null) return;
    if (prefs.get(HiveService.kTripWizardExperiment) != fromFlag) {
      await prefs.put(HiveService.kTripWizardExperiment, fromFlag);
    }
    _resolved = true;
    _emit(fromFlag);
    final analytics = _analytics;
    if (analytics != null) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.tripWizardVariantAssigned,
          properties: {'variant': fromFlag},
        ),
      );
    }
  }

  /// Déconnexion ou changement de compte : le groupe du compte précédent est
  /// oublié (Hive compris), retour à `control` jusqu'à la prochaine lecture.
  Future<void> reset() async {
    _resolved = false;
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

/// Le parcours en étapes ne sert que la création simple : jamais la
/// modification d'un trajet, ni un trajet verrouillé, ni la négociation d'une
/// demande. Un modèle, un brouillon repris ou le passage par la vérification
/// d'identité restent compatibles.
bool shouldUseTripWizard(CreateTripArgs? args, {required bool useWizard}) {
  if (!useWizard) return false;
  if (args == null) return true;
  return args.announcement == null &&
      args.lockContext == null &&
      !args.lockCorridorAndDate &&
      args.negotiationBloc == null;
}
