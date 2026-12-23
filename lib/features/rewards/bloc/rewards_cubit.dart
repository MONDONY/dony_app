import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RewardsState extends Equatable {
  const RewardsState({
    this.filter = RewardStatusFilter.toUse,
    this.rewards,
    this.page = 0,
    this.last = true,
    this.loadingMore = false,
    this.error,
  });

  final RewardStatusFilter filter;

  /// `null` tant que l'onglet n'est pas lu.
  final List<Reward>? rewards;
  final int page;
  final bool last;
  final bool loadingMore;
  final Object? error;

  @override
  List<Object?> get props => [filter, rewards, page, last, loadingMore, error];
}

/// « Mes récompenses » : un onglet à la fois, page après page.
class RewardsCubit extends Cubit<RewardsState> {
  RewardsCubit(this._repository) : super(const RewardsState());

  final RewardsRepository _repository;

  /// Une réponse d'un onglet quitté ou d'une lecture remplacée est ignorée.
  int _request = 0;

  Future<void> select(RewardStatusFilter filter) async {
    final request = ++_request;
    // Même onglet (tirer pour rafraîchir) : la liste reste affichée.
    if (filter != state.filter || state.rewards == null) {
      emit(RewardsState(filter: filter));
    }
    RewardsState next;
    try {
      final page = await _repository.getRewards(filter);
      next = RewardsState(
        filter: filter,
        rewards: page.content,
        last: page.last,
      );
    } catch (e) {
      if (state.rewards != null && state.filter == filter) return;
      next = RewardsState(filter: filter, error: unwrapDioError(e));
    }
    if (!isClosed && request == _request) emit(next);
  }

  Future<void> loadMore() async {
    final current = state;
    final rewards = current.rewards;
    if (rewards == null || current.last || current.loadingMore) return;
    final request = _request;
    RewardsState at({
      List<Reward>? items,
      int? page,
      bool? last,
      bool loadingMore = false,
    }) => RewardsState(
      filter: current.filter,
      rewards: items ?? rewards,
      page: page ?? current.page,
      last: last ?? current.last,
      loadingMore: loadingMore,
    );
    emit(at(loadingMore: true));
    RewardsState next;
    try {
      final result = await _repository.getRewards(
        current.filter,
        page: current.page + 1,
      );
      next = at(
        items: [...rewards, ...result.content],
        page: current.page + 1,
        last: result.last,
      );
    } catch (_) {
      // La suite se redemande au prochain défilement.
      next = at();
    }
    if (!isClosed && request == _request) emit(next);
  }
}
