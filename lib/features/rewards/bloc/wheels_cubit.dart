import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/features/rewards/data/datasources/pending_spin_store.dart';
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

  /// La personne a déjà eu un gain, d'après le serveur ou un tour gagné ici :
  /// « Mes récompenses » reste, même une fois les codes utilisés.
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

/// Tour demandé au serveur : sa clé, et le compte qui l'a joué.
class SpinTicket {
  const SpinTicket._(
    this.kind,
    this.key,
    this._account,
    this._session, {
    required this.replayed,
  });

  final WheelKind kind;
  final String key;

  /// La clé avait déjà servi : la réponse peut venir d'une autre série.
  final bool replayed;
  final String? _account;
  final int _session;
}

/// État des roues du compte connecté, partagé (singleton GetIt) entre l'onglet
/// Moi, l'écran de la roue et la saisie du code promo.
class WheelsCubit extends Cubit<WheelsState> {
  WheelsCubit(
    this._repository,
    this._analytics, {
    PendingSpinStore? pendingSpins,
    String? Function()? accountId,
    DateTime Function()? now,
    String Function()? newKey,
  }) : _pendingSpins = pendingSpins ?? PendingSpinStore(),
       _accountId = accountId ?? (() => null),
       _now = now ?? DateTime.now,
       _newKey = newKey ?? const Uuid().v4,
       super(const WheelsState());

  final RewardsRepository _repository;
  final AnalyticsService _analytics;
  final PendingSpinStore _pendingSpins;
  final String? Function() _accountId;
  final DateTime Function() _now;
  final String Function() _newKey;

  /// Clé d'un tour dont le résultat n'a pas été montré, par roue (copie en
  /// mémoire de [PendingSpinStore]).
  final Map<WheelKind, String> _pendingKeys = {};

  /// Résultat reçu mais pas montré (écran quitté pendant le tour), par roue.
  final Map<WheelKind, WheelSpin> _unseen = {};

  /// Incrémenté par [reset] : une réponse du compte précédent est ignorée.
  int _session = 0;

  /// Incrémenté par un tour appliqué ou un rappel réglé : une lecture partie
  /// avant porte un état périmé.
  int _revision = 0;

  /// Mesure de la roue : jamais le code gagné ni l'identité.
  void track(String event, [Map<String, Object> properties = const {}]) =>
      unawaited(_analytics.logEvent(event, properties: properties));

  /// Compte rendu au serveur, sans attendre : un échec ne change rien ici.
  Future<void> recordDisplay(String moment, String action) async {
    try {
      await _repository.recordDisplay(moment, action);
    } catch (e) {
      AppLog.warn('wheel_display_failed', data: {'error': '$e'});
    }
  }

  DateTime serverNow() => _now().add(state.clockOffset);

  /// Tour resté sans résultat montré, à rejouer tel quel ; `null` sinon.
  Future<SpinTicket?> pendingSpin(WheelKind kind) async {
    final session = _session;
    final account = _accountId();
    final key =
        _pendingKeys[kind] ??
        (account == null ? null : await _pendingSpins.read(account, kind));
    if (key == null || session != _session) return null;
    _pendingKeys[kind] = key;
    return SpinTicket._(kind, key, account, session, replayed: true);
  }

  /// Ouvre un tour. La clé est écrite avant l'appel : fermer l'app de force
  /// ne perd pas un gain.
  Future<SpinTicket> beginSpin(WheelKind kind) async {
    final pending = await pendingSpin(kind);
    if (pending != null) return pending;
    final session = _session;
    final account = _accountId();
    final key = _newKey();
    _pendingKeys[kind] = key;
    if (account != null) await _pendingSpins.write(account, kind, key);
    return SpinTicket._(kind, key, account, session, replayed: false);
  }

  /// Faux après un changement de compte : la réponse ne concerne plus
  /// personne ici, la clé reste au compte qui a joué.
  bool isCurrent(SpinTicket ticket) => !isClosed && ticket._session == _session;

  /// Résultat montré, ou tour refusé : la clé ne servira plus.
  void settleSpin(SpinTicket ticket) {
    final account = ticket._account;
    if (account != null) {
      unawaited(_pendingSpins.write(account, ticket.kind, null));
    }
    if (isCurrent(ticket)) _pendingKeys.remove(ticket.kind);
  }

  /// Écran quitté avant de voir le résultat : il sera montré à la prochaine
  /// ouverture d'une roue.
  void keepUnseen(SpinTicket ticket, WheelSpin spin) {
    if (!isCurrent(ticket)) return;
    _unseen[ticket.kind] = spin;
    unawaited(load());
  }

  WheelSpin? takeUnseen(WheelKind kind) => _unseen.remove(kind);

  /// Relit l'état. Vrai si la réponse est appliquée ; faux si la lecture a
  /// échoué ou si l'état a changé entre-temps.
  Future<bool> load() async {
    final session = _session;
    final revision = _revision;
    if (state.overview == null) {
      emit(const WheelsState(status: WheelsStatus.loading));
    }
    try {
      final overview = await _repository.getWheels();
      if (isClosed || session != _session || revision != _revision) {
        return false;
      }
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
          hadRewards:
              state.hadRewards ||
              overview.hasRewards ||
              overview.rewardsToUse > 0,
        ),
      );
      return true;
    } catch (e) {
      if (isClosed || session != _session) return false;
      final error = unwrapDioError(e);
      if (error is NotFoundException) {
        emit(const WheelsState(status: WheelsStatus.unavailable));
      } else if (state.overview == null) {
        emit(WheelsState(status: WheelsStatus.failure, error: error));
      }
      // Lecture déjà réussie : la dernière reste affichée.
      return false;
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
        ),
        hadRewards: spin.won ? true : null,
      ),
    );
    // Le nombre de récompenses à utiliser vient du serveur.
    if (spin.won) unawaited(load());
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
      track(AnalyticsEvents.wheelAgeConfirmed);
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
    // Une lecture partie avant ce geste porte l'ancien réglage.
    _revision++;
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
    _revision++;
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
    _unseen.clear();
    emit(const WheelsState());
  }
}
