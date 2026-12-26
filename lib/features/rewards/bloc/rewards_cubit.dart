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

  /// Ouvre un onglet, ou relit celui qui est affiché (la liste reste). Rend
  /// l'erreur d'une relecture ratée, que la liste gardée ne montre pas.
  Future<Object?> select(RewardStatusFilter filter) async {
    final request = ++_request;
    final shown = filter == state.filter ? state.rewards : null;
    if (shown == null) {
      emit(RewardsState(filter: filter));
    } else if (state.loadingMore) {
      // La page suivante en route est abandonnée avec l'ancienne liste.
      emit(_with(state));
    }
    _refreshing = true;
    RewardsState? next;
    Object? failure;
    try {
      final page = await _repository.getRewards(filter);
      next = RewardsState(
        filter: filter,
        rewards: page.content,
        last: page.last,
      );
    } catch (e) {
      failure = unwrapDioError(e);
      if (shown == null) next = RewardsState(filter: filter, error: failure);
    }
    if (isClosed || request != _request) return null;
    _refreshing = false;
    if (next != null) {
      emit(next);
      return null;
    }
    return failure;
  }

  bool _refreshing = false;

  static RewardsState _with(
    RewardsState s, {
    List<Reward>? items,
    int? page,
    bool? last,
    bool loadingMore = false,
  }) => RewardsState(
    filter: s.filter,
    rewards: items ?? s.rewards,
    page: page ?? s.page,
    last: last ?? s.last,
    loadingMore: loadingMore,
  );

  Future<void> loadMore() async {
    final current = state;
    final rewards = current.rewards;
    if (rewards == null || current.last || current.loadingMore || _refreshing) {
      return;
    }
    final request = _request;
    emit(_with(current, loadingMore: true));
    RewardsState next;
    try {
      final result = await _repository.getRewards(
        current.filter,
        page: current.page + 1,
      );
      // Un code obtenu entre deux pages décale la suivante d'une ligne.
      final known = {for (final r in rewards) r.id};
      next = _with(
        current,
        items: [...rewards, ...result.content.where((r) => known.add(r.id))],
        page: current.page + 1,
        last: result.last,
      );
    } catch (_) {
      // La suite se redemande au prochain défilement.
      next = _with(current);
    }
    if (!isClosed && request == _request) emit(next);
  }
}
