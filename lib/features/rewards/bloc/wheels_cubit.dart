import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

enum WheelsStatus {
  initial,
  loading,
  loaded,

  /// Route inconnue du back (404).
  unavailable,

  /// Échec avant toute lecture réussie.
  failure,
}

class WheelsState extends Equatable {
  const WheelsState({
    this.status = WheelsStatus.initial,
    this.overview,
    this.clockOffset = Duration.zero,
    this.error,
    this.reminderBusy = false,
    this.ageBusy = false,
    this.hadRewards = false,
  });

  final WheelsStatus status;
  final WheelsOverview? overview;

  /// Écart entre l'heure du serveur et celle du téléphone : le compte à
  /// rebours ne dépend pas de l'horloge du téléphone.
  final Duration clockOffset;
  final Object? error;
  final bool reminderBusy;

  /// Confirmation de la majorité en cours d'envoi.
  final bool ageBusy;

  /// Une lecture de cette session a montré des récompenses : « Mes
  /// récompenses » reste, même une fois les codes utilisés.
  final bool hadRewards;

  /// Au moins une roue ouverte, lecture réussie.
  bool get wheelVisible => overview != null && !overview!.allClosed;

  /// Les récompenses survivent à la fermeture des roues : un code gagné reste
  /// valable. Un back sans la route (404) masque tout.
  bool get rewardsVisible => overview != null && (wheelVisible || hadRewards);

  WheelsState copyWith({
    WheelsOverview? overview,
    bool? reminderBusy,
    bool? ageBusy,
    bool? hadRewards,
  }) => WheelsState(
    status: status,
    overview: overview ?? this.overview,
    clockOffset: clockOffset,
    error: error,
    reminderBusy: reminderBusy ?? this.reminderBusy,
    ageBusy: ageBusy ?? this.ageBusy,
    hadRewards: hadRewards ?? this.hadRewards,
  );

  @override
  List<Object?> get props => [
    status,
    overview,
    clockOffset,
    error,
    reminderBusy,
    ageBusy,
    hadRewards,
  ];
}

/// État des roues du compte connecté, partagé (singleton GetIt) entre l'onglet
/// Moi, l'écran de la roue et la saisie du code promo.
class WheelsCubit extends Cubit<WheelsState> {
  WheelsCubit(
    this._repository, {
    DateTime Function()? now,
    String Function()? newKey,
  }) : _now = now ?? DateTime.now,
       _newKey = newKey ?? const Uuid().v4,
       super(const WheelsState());

  final RewardsRepository _repository;
  final DateTime Function() _now;
  final String Function() _newKey;

  /// Clé d'un tour resté sans réponse, par roue. Gardée ici et non par
  /// l'écran : quitter la roue puis revenir rejoue le même tour.
  final Map<WheelKind, String> _pendingKeys = {};

  /// Incrémenté par [reset] : une réponse du compte précédent est ignorée.
  int _session = 0;

  /// Incrémenté quand un tour est appliqué : une lecture partie avant lui
  /// porte un état périmé.
  int _revision = 0;

  DateTime serverNow() => _now().add(state.clockOffset);

  String spinKey(WheelKind kind) => _pendingKeys.putIfAbsent(kind, _newKey);

  void clearSpinKey(WheelKind kind) => _pendingKeys.remove(kind);

  Future<void> load() async {
    final session = _session;
    final revision = _revision;
    if (state.overview == null) {
      emit(const WheelsState(status: WheelsStatus.loading));
    }
    try {
      final overview = await _repository.getWheels();
      if (isClosed || session != _session || revision != _revision) return;
      final serverTime = overview.serverTime;
      emit(
        WheelsState(
          status: WheelsStatus.loaded,
          overview: overview,
          clockOffset: serverTime == null
              ? Duration.zero
              : serverTime.difference(_now()),
          reminderBusy: state.reminderBusy,
          ageBusy: state.ageBusy,
          hadRewards: state.hadRewards || overview.rewardsToUse > 0,
        ),
      );
    } catch (e) {
      if (isClosed || session != _session) return;
      final error = unwrapDioError(e);
      if (error is NotFoundException) {
        emit(const WheelsState(status: WheelsStatus.unavailable));
      } else if (state.overview == null) {
        emit(WheelsState(status: WheelsStatus.failure, error: error));
      }
      // Lecture déjà réussie : la dernière reste affichée.
    }
  }

  /// Applique le résultat d'un tour, une fois la roue arrêtée.
  void applySpin(WheelKind kind, WheelSpin spin) {
    final overview = state.overview;
    if (isClosed || overview == null) return;
    _revision++;
    emit(
      state.copyWith(
        overview: overview.copyWith(
          normal: kind == WheelKind.normal ? spin.wheel : null,
          gold: kind == WheelKind.gold ? spin.wheel : null,
          rewardsToUse: overview.rewardsToUse + (spin.code == null ? 0 : 1),
        ),
        hadRewards: spin.won ? true : null,
      ),
    );
  }

  /// « J'ai 18 ans ou plus » : enregistre la confirmation puis relit la roue.
  /// Rend l'erreur à afficher, `null` si tout va bien.
  Future<Object?> confirmAdult() async {
    if (state.overview == null || state.ageBusy) return null;
    final session = _session;
    emit(state.copyWith(ageBusy: true));
    Object? failure;
    try {
      await _repository.confirmAdult();
      if (session == _session) await load();
    } catch (e) {
      failure = unwrapDioError(e);
    }
    if (isClosed || session != _session) return null;
    emit(state.copyWith(ageBusy: false));
    return failure;
  }

  /// Règle le rappel. L'interrupteur bouge tout de suite et revient si le
  /// serveur refuse ; rend l'erreur à afficher, `null` si tout va bien.
  Future<Object?> setReminder({required bool enabled}) async {
    final overview = state.overview;
    if (overview == null || state.reminderBusy) return null;
    final session = _session;
    emit(
      state.copyWith(
        overview: overview.copyWith(reminderEnabled: enabled),
        reminderBusy: true,
      ),
    );
    Object? failure;
    try {
      await _repository.setReminder(enabled: enabled);
    } catch (e) {
      failure = unwrapDioError(e);
    }
    if (isClosed || session != _session) return null;
    emit(
      state.copyWith(
        overview: state.overview?.copyWith(
          reminderEnabled: failure == null ? enabled : !enabled,
        ),
        reminderBusy: false,
      ),
    );
    return failure;
  }

  /// Déconnexion ou changement de compte.
  void reset() {
    _session++;
    _pendingKeys.clear();
    emit(const WheelsState());
  }
}
