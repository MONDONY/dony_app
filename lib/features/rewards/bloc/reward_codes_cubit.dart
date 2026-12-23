import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Codes à utiliser proposés sous la saisie du code promo. Vide tant qu'il
/// n'y a rien à proposer, y compris en cas d'échec : la saisie reste libre.
class RewardCodesCubit extends Cubit<List<Reward>> {
  RewardCodesCubit(this._repository, this._wheels) : super(const []);

  final RewardsRepository _repository;
  final WheelsCubit _wheels;

  Future<void> load() async {
    if (_wheels.state.overview == null) await _wheels.load();
    if (!_wheels.state.isVisible) return;
    try {
      final page = await _repository.getRewards(RewardStatusFilter.toUse);
      if (isClosed) return;
      emit(page.content.where((r) => r.code?.isNotEmpty ?? false).toList());
    } catch (_) {
      return;
    }
  }
}
