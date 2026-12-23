import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum WheelSpinPhase {
  idle,

  /// La roue tourne, le serveur n'a pas encore répondu.
  spinning,

  /// Résultat reçu : la roue ralentit vers la case tirée.
  landing,

  /// Arrêtée sur la case, résultat annoncé.
  settled,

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

  /// Cases figées au départ du tour : la réponse peut en changer, et la roue
  /// arrêtée doit rester celle qui a tourné.
  final List<WheelPrize> segments;
  final WheelSpin? spin;

  /// Règles lues pendant le tour pour citer les frais minimum d'un code.
  final WheelRules? rules;
  final Object? error;

  bool get isBusy =>
      phase == WheelSpinPhase.spinning || phase == WheelSpinPhase.landing;

  @override
  List<Object?> get props => [phase, segments, spin, rules, error];
}

/// Un tour de roue, du toucher à l'arrêt sur la case tirée par le serveur.
class WheelSpinCubit extends Cubit<WheelSpinState> {
  WheelSpinCubit(this._repository, this._wheels, this.kind)
    : super(const WheelSpinState());

  final RewardsRepository _repository;
  final WheelsCubit _wheels;
  final WheelKind kind;

  WheelRules? _rules;

  Future<void> spin() async {
    if (state.isBusy) return;
    final wheel = _wheels.state.overview?.wheel(kind);
    final retrying = state.phase == WheelSpinPhase.failed;
    if (wheel == null || (!retrying && !wheel.isReady)) return;
    final segments = retrying ? state.segments : wheel.segments;
    emit(WheelSpinState(phase: WheelSpinPhase.spinning, segments: segments));
    unawaited(_loadRules());
    try {
      final result = await _repository.spin(kind, _wheels.spinKey(kind));
      _wheels.clearSpinKey(kind);
      if (isClosed) {
        _wheels.applySpin(kind, result);
        return;
      }
      if (result.segmentIndex < 0 || result.segmentIndex >= segments.length) {
        // La case n'existe pas sur la roue affichée : ne rien inventer.
        _wheels.applySpin(kind, result);
        emit(const WheelSpinState());
        return;
      }
      emit(
        WheelSpinState(
          phase: WheelSpinPhase.landing,
          segments: segments,
          spin: result,
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      final refused =
          error is ConflictException ||
          error is ForbiddenException ||
          error is NotFoundException ||
          error is ValidationException;
      if (refused) {
        // Refus métier : aucun tour n'a eu lieu, l'état affiché est périmé.
        _wheels.clearSpinKey(kind);
        unawaited(_wheels.load());
      }
      if (isClosed) return;
      emit(
        WheelSpinState(
          phase: refused ? WheelSpinPhase.idle : WheelSpinPhase.failed,
          segments: refused ? const [] : segments,
          error: error,
        ),
      );
    }
  }

  /// La roue s'est arrêtée sur la case.
  void landed() {
    final result = state.spin;
    if (state.phase != WheelSpinPhase.landing || result == null) return;
    emit(
      WheelSpinState(
        phase: WheelSpinPhase.settled,
        segments: state.segments,
        spin: result,
        rules: _rules,
      ),
    );
    _wheels.applySpin(kind, result);
  }

  /// Résultat vu : la roue rejoue, ou laisse place à son état d'attente.
  void acknowledge() {
    if (state.phase == WheelSpinPhase.settled) emit(const WheelSpinState());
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
    // Quittée pendant le ralentissement : le tour est joué, l'état avance.
    if (state.phase == WheelSpinPhase.landing && result != null) {
      _wheels.applySpin(kind, result);
    }
    return super.close();
  }
}
