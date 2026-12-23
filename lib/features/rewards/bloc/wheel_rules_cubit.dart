import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WheelRulesState extends Equatable {
  const WheelRulesState({this.rules, this.error});

  final WheelRules? rules;
  final Object? error;

  @override
  List<Object?> get props => [rules, error];
}

/// Règles et chances de gain d'une roue ; chargement tant que l'état est vide.
class WheelRulesCubit extends Cubit<WheelRulesState> {
  WheelRulesCubit(this._repository, this.kind) : super(const WheelRulesState());

  final RewardsRepository _repository;
  final WheelKind kind;

  Future<void> load() async {
    emit(const WheelRulesState());
    WheelRulesState next;
    try {
      next = WheelRulesState(rules: await _repository.getRules(kind));
    } catch (e) {
      next = WheelRulesState(error: unwrapDioError(e));
    }
    if (!isClosed) emit(next);
  }
}
