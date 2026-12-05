import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class MemberActivityEvent extends Equatable {
  const MemberActivityEvent();

  @override
  List<Object?> get props => [];
}

/// Lit la première page. [trackView] : ouverture de l'écran (vue tracée).
class MemberActivityRequested extends MemberActivityEvent {
  const MemberActivityRequested({this.trackView = false});

  final bool trackView;

  @override
  List<Object?> get props => [trackView];
}

/// « Voir plus » : ajoute la page suivante.
class MemberActivityMoreRequested extends MemberActivityEvent {
  const MemberActivityMoreRequested();
}

enum MemberActivityStatus { loading, loaded, unavailable, failure }

class MemberActivityState extends Equatable {
  const MemberActivityState({
    this.status = MemberActivityStatus.loading,
    this.items = const [],
    this.page = 0,
    this.last = false,
    this.loadingMore = false,
    this.error,
    this.moreError,
  });

  final MemberActivityStatus status;

  /// Étapes faites par le membre, les plus récentes d'abord.
  final List<MemberActivityModel> items;

  /// Dernière page lue.
  final int page;

  /// Plus rien à lire après [page].
  final bool last;
  final bool loadingMore;

  /// Erreur de lecture de la première page.
  final AppException? error;

  /// Page suivante en échec : la liste reste, l'écran le dit.
  final AppException? moreError;

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    last,
    loadingMore,
    error,
    moreError,
  ];
}

/// Activités d'un membre de l'équipe (étapes du suivi faites sur les trajets
/// de la société), page par page. Jamais de nom de client, de téléphone ni de
/// montant : le back ne les envoie pas.
class MemberActivityBloc
    extends Bloc<MemberActivityEvent, MemberActivityState> {
  MemberActivityBloc(this._repository, this._analytics, this._linkId)
    : super(const MemberActivityState()) {
    on<MemberActivityRequested>(_onRequested);
    on<MemberActivityMoreRequested>(_onMoreRequested);
  }

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;
  final String _linkId;

  Future<void> _onRequested(
    MemberActivityRequested event,
    Emitter<MemberActivityState> emit,
  ) async {
    if (state.status != MemberActivityStatus.loading) {
      emit(const MemberActivityState());
    }
    try {
      final page = await _repository.memberActivity(_linkId, 0);
      emit(
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: page.content,
          page: page.page,
          last: page.last,
        ),
      );
      if (event.trackView) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.companyTeamActivityViewed,
            properties: {'count': page.content.length, 'has_more': !page.last},
          ),
        );
      }
    } on StoresUnavailableException {
      emit(const MemberActivityState(status: MemberActivityStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      emit(
        MemberActivityState(status: MemberActivityStatus.failure, error: error),
      );
      if (event.trackView) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.companyTeamActivityLoadFailed,
            properties: {'error_code': error.code ?? 'unknown'},
          ),
        );
      }
    }
  }

  Future<void> _onMoreRequested(
    MemberActivityMoreRequested event,
    Emitter<MemberActivityState> emit,
  ) async {
    final current = state;
    if (current.status != MemberActivityStatus.loaded ||
        current.last ||
        current.loadingMore) {
      return;
    }
    emit(_copy(current, loadingMore: true));
    try {
      final next = await _repository.memberActivity(_linkId, current.page + 1);
      emit(
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: [...current.items, ...next.content],
          page: next.page,
          last: next.last,
        ),
      );
    } catch (e) {
      emit(_copy(current, moreError: unwrapDioError(e)));
    }
  }

  static MemberActivityState _copy(
    MemberActivityState s, {
    bool loadingMore = false,
    AppException? moreError,
  }) => MemberActivityState(
    status: s.status,
    items: s.items,
    page: s.page,
    last: s.last,
    loadingMore: loadingMore,
    moreError: moreError,
  );
}
