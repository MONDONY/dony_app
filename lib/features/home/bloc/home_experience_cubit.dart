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

/// Groupe du test A/B de l'accueil, stable pour la personne.
///
/// Lu une fois par session ([resolve]). Une variante reçue (`control` ou
/// `test`) est gardée dans Hive (`user_prefs`, vidé à la déconnexion) : la
/// personne ne change pas de groupe d'un lancement à l'autre, même si le flag
/// répond plus tard ou plus du tout. Sans variante (mesure inactive, flag
/// absent ou éteint), l'état reste `control` et rien n'est gardé : la
/// personne pourra entrer dans le test quand il sera lancé.
class HomeExperienceCubit extends Cubit<HomeExperience> {
  HomeExperienceCubit(this._flags, this._hive) : super(HomeExperience.control);

  final FeatureFlagsService _flags;
  final HiveService _hive;

  bool _resolved = false;
  Future<void>? _pending;

  /// `true` une fois le groupe connu (lu dans Hive ou reçu du flag).
  bool get isResolved => _resolved;

  /// Détermine le groupe. Sans effet une fois résolu ; deux appels
  /// simultanés partagent la même lecture.
  Future<void> resolve() {
    if (_resolved) return Future.value();
    return _pending ??= _resolve().whenComplete(() => _pending = null);
  }

  Future<void> _resolve() async {
    final stored = _parse(_hive.userPrefs.get(HiveService.kHomeExperience));
    if (stored != null) {
      _settle(stored);
      return;
    }
    final fromFlag = _parse(await _flags.variant(kHomeExperienceFlag));
    if (fromFlag == null) return;
    await _hive.userPrefs.put(HiveService.kHomeExperience, fromFlag.name);
    _settle(fromFlag);
  }

  void _settle(HomeExperience value) {
    _resolved = true;
    if (!isClosed) emit(value);
  }

  static HomeExperience? _parse(Object? raw) => switch (raw) {
    'control' => HomeExperience.control,
    'test' => HomeExperience.test,
    _ => null,
  };
}
