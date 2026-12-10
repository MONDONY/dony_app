import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Version de l'accueil montrée à la personne pendant le test A/B.
///
/// `control` : l'accueil actuel (onglet Rechercher, carte et liste, carte de
/// trajet actuelle). `test` : le nouvel accueil (services, liste par défaut,
/// carte compacte, autres départs en bandeau). Tant que le nouvel accueil
/// n'est pas livré, les deux groupes voient l'accueil actuel : seule la
/// mesure les distingue.
enum HomeExperience { control, test }

/// Flag PostHog multivarié du test A/B de l'accueil (variantes `control` et
/// `test`).
const kHomeExperienceFlag = 'accueil-nouvelle-experience';

/// Groupe du test A/B de l'accueil.
///
/// **Le flag PostHog prime.** Il est relu à chaque session ([resolve], à
/// l'ouverture de l'accueil) : PostHog rend toujours la même variante à la
/// même personne, donc le groupe reste stable, et un changement fait dans
/// PostHog s'applique au lancement suivant. C'est l'arrêt d'urgence : passer
/// le flag à 100 % `control` ramène tout le monde sur l'accueil actuel.
///
/// La dernière variante reçue est gardée dans Hive (`user_prefs`, vidé à la
/// déconnexion) et ne sert que de secours, quand le flag ne répond pas (hors
/// ligne, trop lent, pas encore chargé, mesure inactive) : la personne garde
/// alors son groupe, et le flag sera redemandé au prochain [resolve]. Sans
/// variante ni secours : `control`.
///
/// Éteindre le flag ne suffit pas comme arrêt d'urgence : le SDK rend alors
/// `null`, comme un flag pas encore chargé, et le secours s'applique.
///
/// **Connexion après l'ouverture.** Lu avant la connexion, le flag l'est pour
/// un visiteur anonyme, qui n'est dans aucun groupe ciblé : le groupe reste
/// inconnu. Le SDK recharge les flags après l'identification
/// ([FeatureFlagsService.reloaded]) : tant que le groupe est inconnu, il est
/// relu à ce moment, et l'accueil change aussitôt, sans attendre un nouveau
/// lancement. Un groupe déjà connu n'est jamais relu pendant la session.
///
/// **Déconnexion.** [reset] oublie le groupe du compte précédent : le
/// suivant relit le sien à sa connexion.
class HomeExperienceCubit extends Cubit<HomeExperience> {
  HomeExperienceCubit(this._flags, this._hive) : super(HomeExperience.control) {
    _reloadSub = _flags.reloaded.listen((_) {
      if (!_resolved) unawaited(resolve());
    });
  }

  final FeatureFlagsService _flags;
  final HiveService _hive;
  StreamSubscription<void>? _reloadSub;

  bool _resolved = false;
  Future<void>? _pending;

  /// `true` une fois le flag lu pendant cette session.
  bool get isResolved => _resolved;

  /// Lit le flag. Sans effet une fois lu pendant la session ; deux appels
  /// simultanés partagent la même lecture.
  Future<void> resolve() {
    if (_resolved) return Future.value();
    return _pending ??= _resolve().whenComplete(() => _pending = null);
  }

  Future<void> _resolve() async {
    final fromFlag = _parse(await _flags.variant(kHomeExperienceFlag));
    final prefs = _hive.userPrefs;
    if (fromFlag != null) {
      if (prefs.get(HiveService.kHomeExperience) != fromFlag.name) {
        await prefs.put(HiveService.kHomeExperience, fromFlag.name);
      }
      _resolved = true;
      _emit(fromFlag);
      return;
    }
    final fallback = _parse(prefs.get(HiveService.kHomeExperience));
    if (fallback != null) _emit(fallback);
  }

  /// Déconnexion ou changement de compte : le groupe du compte précédent est
  /// oublié (Hive, son secours, est vidé par `AuthBloc`), l'accueil revient à
  /// `control` jusqu'à la prochaine lecture du flag.
  void reset() {
    _resolved = false;
    _emit(HomeExperience.control);
  }

  @override
  Future<void> close() async {
    await _reloadSub?.cancel();
    return super.close();
  }

  void _emit(HomeExperience value) {
    if (!isClosed) emit(value);
  }

  static HomeExperience? _parse(Object? raw) => switch (raw) {
    'control' => HomeExperience.control,
    'test' => HomeExperience.test,
    _ => null,
  };
}
