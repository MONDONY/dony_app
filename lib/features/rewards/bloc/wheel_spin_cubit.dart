import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum WheelSpinPhase {
  idle,

  /// Un tour resté sans résultat montré est redemandé à l'ouverture.
  resolving,

  /// La roue tourne, le serveur n'a pas encore répondu.
  spinning,

  /// Résultat reçu : la roue ralentit vers la case tirée.
  landing,

  /// Arrêtée sur la case, résultat annoncé.
  settled,

  /// Résultat qui ne se lit pas sur la roue affichée (tour précédent, autre
  /// série, case inconnue) : montré sans y poser la flèche.
  revealed,

  /// Aucune réponse : aucun résultat n'est montré, le même tour se rejoue.
  failed,
}

class WheelSpinState extends Equatable {
  const WheelSpinState({
    this.phase = WheelSpinPhase.idle,
    this.segments = const [],
    this.spin,
    this.rules,
    this.error,
  });

  final WheelSpinPhase phase;

  /// Cases du tour : figées au départ, puis celles du tirage dès la réponse.
  /// La roue arrêtée ne prend pas celles de l'état suivant.
  final List<WheelPrize> segments;
  final WheelSpin? spin;

  /// Règles lues pendant le tour pour citer les frais minimum d'un code.
  final WheelRules? rules;
  final Object? error;

  bool get isBusy =>
      phase == WheelSpinPhase.resolving ||
      phase == WheelSpinPhase.spinning ||
      phase == WheelSpinPhase.landing;

  /// La roue elle-même porte l'état du tour.
  bool get isOnWheel => switch (phase) {
    WheelSpinPhase.idle ||
    WheelSpinPhase.resolving ||
    WheelSpinPhase.revealed => false,
    _ => true,
  };

  @override
  List<Object?> get props => [phase, segments, spin, rules, error];
}

/// Un tour de roue, du toucher à l'arrêt sur la case tirée par le serveur.
class WheelSpinCubit extends Cubit<WheelSpinState> {
  WheelSpinCubit(
    this._repository,
    this._wheels,
    this.kind, {
    this.source = 'screen',
  }) : super(const WheelSpinState());

  final RewardsRepository _repository;
  final WheelsCubit _wheels;
  final WheelKind kind;

  /// Surface mesurée : `screen` ou `modal`.
  final String source;

  static const _rulesWait = Duration(seconds: 2);

  WheelRules? _rules;
  SpinTicket? _ticket;
  bool _lookingUp = false;
  bool Function() _isShown = () => true;

  /// La surface qui montre la roue dit si elle est encore à l'écran. Pendant
  /// son animation de fermeture, plus aucun résultat n'est annoncé : il est
  /// gardé pour la prochaine ouverture.
  void attach(bool Function() isShown) => _isShown = isShown;

  /// À l'ouverture d'une roue, quel que soit son statut : montre le résultat
  /// d'un tour quitté, coupé, ou interrompu par la fermeture de l'app.
  Future<void> resolvePending() async {
    if (_lookingUp || state.phase != WheelSpinPhase.idle) return;
    _lookingUp = true;
    final ticket = await _wheels.pendingSpin(kind);
    _lookingUp = false;
    // Un tour a pu partir entre-temps : il reprend la même clé.
    if (ticket == null || isClosed || state.phase != WheelSpinPhase.idle) {
      return;
    }
    emit(const WheelSpinState(phase: WheelSpinPhase.resolving));
    _ticket = ticket;
    final unseen = _wheels.takeUnseen(kind);
    // Le gain n'attend pas des règles lentes : elles ne citent que les frais.
    final rules = _loadRules().timeout(_rulesWait, onTimeout: () {});
    if (unseen != null) {
      await rules;
      _reveal(ticket, unseen);
      return;
    }
    try {
      final result = await _repository.spin(kind, ticket.key);
      await rules;
      _reveal(ticket, result);
    } catch (e) {
      _onError(ticket, unwrapDioError(e), const []);
    }
  }

  Future<void> spin() async {
    if (state.isBusy) return;
    final wheel = _wheels.state.overview?.wheel(kind);
    final retrying = state.phase == WheelSpinPhase.failed;
    if (wheel == null || (!retrying && !wheel.isReady)) return;
    final segments = retrying && state.segments.isNotEmpty
        ? state.segments
        : wheel.segments;
    emit(WheelSpinState(phase: WheelSpinPhase.spinning, segments: segments));
    final ticket = _ticket = await _wheels.beginSpin(kind);
    unawaited(_loadRules());
    try {
      final result = await _repository.spin(kind, ticket.key);
      if (isClosed) {
        _wheels.keepUnseen(ticket, result);
        return;
      }
      // Les cases du tirage priment sur celles de l'écran : la roue se
      // redessine avec elles avant de ralentir.
      final drawn = result.segments.isEmpty ? segments : result.segments;
      final index = result.segmentIndex;
      final readable =
          index >= 0 &&
          index < drawn.length &&
          drawn[index].isSameLot(result.prize);
      if (!readable) {
        _reveal(ticket, result);
        return;
      }
      if (_dropIfStale(ticket)) return;
      emit(
        WheelSpinState(
          phase: WheelSpinPhase.landing,
          segments: drawn,
          spin: result,
        ),
      );
    } catch (e) {
      _onError(ticket, unwrapDioError(e), segments);
    }
  }

  /// Compte changé pendant le tour : rien à montrer au suivant.
  bool _dropIfStale(SpinTicket ticket) {
    if (_wheels.isCurrent(ticket)) return false;
    if (!isClosed) emit(const WheelSpinState());
    return true;
  }

  /// Montre un résultat sans le poser sur la roue affichée. Son état de roue
  /// peut dater d'une autre série : on relit au lieu de l'appliquer.
  void _reveal(SpinTicket ticket, WheelSpin result) {
    if (_dropIfStale(ticket)) return;
    if (isClosed || !_isShown()) {
      _wheels.keepUnseen(ticket, result);
      return;
    }
    _wheels.settleSpin(ticket);
    _track(result, late: true);
    emit(
      WheelSpinState(
        phase: WheelSpinPhase.revealed,
        spin: result,
        rules: _rules,
      ),
    );
    unawaited(_wheels.load());
  }

  void _onError(
    SpinTicket ticket,
    AppException error,
    List<WheelPrize> segments,
  ) {
    // Surface en train de se fermer : la clé reste, le tour se redemande.
    if (_dropIfStale(ticket) || (!isClosed && !_isShown())) return;
    // Sans code de la roue (passerelle, session, conflit d'écriture), rien ne
    // dit que le tour n'a pas eu lieu : la clé reste.
    final refused =
        error is ValidationException ||
        ((error is ConflictException ||
                error is ForbiddenException ||
                error is NotFoundException) &&
            (error.code?.startsWith('wheel-') ?? false));
    if (refused) {
      // Refus métier : aucun tour n'a eu lieu, l'état affiché est périmé.
      _wheels.settleSpin(ticket);
      unawaited(_wheels.load());
    }
    if (segments.isNotEmpty) {
      _wheels.track(AnalyticsEvents.wheelSpinFailed, {
        'kind': kind.wire,
        'source': source,
        'error_code': error.code ?? 'unknown',
      });
    }
    if (isClosed) return;
    // À l'ouverture (`segments` vide), l'échec se tait : la clé reste, le
    // tour se redemande au prochain passage ou au prochain toucher.
    emit(
      segments.isEmpty
          ? const WheelSpinState()
          : WheelSpinState(
              phase: refused ? WheelSpinPhase.idle : WheelSpinPhase.failed,
              segments: refused ? const [] : segments,
              error: error,
            ),
    );
  }

  void _track(WheelSpin result, {required bool late}) =>
      _wheels.track(AnalyticsEvents.wheelSpun, {
        'kind': kind.wire,
        'source': source,
        'won': result.won,
        'prize': result.prize.type.name,
        if (result.prize.type == WheelPrizeType.feeCode)
          'percent': result.prize.percent,
        'late': late,
      });

  /// La roue s'est arrêtée sur la case. Surface en train de se fermer : sans
  /// effet, [close] garde le résultat.
  void landed() {
    if (!_isShown()) return;
    final result = state.spin;
    final ticket = _ticket;
    if (state.phase != WheelSpinPhase.landing ||
        result == null ||
        ticket == null ||
        _dropIfStale(ticket)) {
      return;
    }
    _wheels.settleSpin(ticket);
    _track(result, late: false);
    emit(
      WheelSpinState(
        phase: WheelSpinPhase.settled,
        segments: state.segments,
        spin: result,
        rules: _rules,
      ),
    );
    if (ticket.replayed) {
      unawaited(_wheels.load());
    } else {
      _wheels.applySpin(kind, result);
    }
  }

  /// Résultat vu : la roue rejoue, ou laisse place à son état d'attente.
  void acknowledge() {
    if (state.phase == WheelSpinPhase.settled ||
        state.phase == WheelSpinPhase.revealed) {
      emit(const WheelSpinState());
    }
  }

  Future<void> _loadRules() async {
    if (_rules != null) return;
    try {
      _rules = await _repository.getRules(kind);
    } catch (_) {
      // Facultatif : la feuille du gain reste vraie sans le montant.
      _rules = null;
    }
  }

  @override
  Future<void> close() {
    final result = state.spin;
    final ticket = _ticket;
    // Quittée pendant le ralentissement : le résultat reste à montrer.
    if (state.phase == WheelSpinPhase.landing &&
        result != null &&
        ticket != null) {
      _wheels.keepUnseen(ticket, result);
    }
    return super.close();
  }
}
