import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Codes à utiliser proposés sous la saisie du code promo. Vide tant qu'il
/// n'y a rien à proposer, y compris en cas d'échec ou sur un back sans la
/// route : la saisie reste libre. Ne dépend pas de la roue, un code gagné
/// reste valable une fois celle-ci fermée.
class RewardCodesCubit extends Cubit<List<Reward>> {
  RewardCodesCubit(this._repository) : super(const []);

  final RewardsRepository _repository;

  Future<void> load() async {
    try {
      final page = await _repository.getRewards(RewardStatusFilter.toUse);
      if (isClosed) return;
      emit(page.content.where((r) => r.code?.isNotEmpty ?? false).toList());
    } catch (_) {
      return;
    }
  }
}
