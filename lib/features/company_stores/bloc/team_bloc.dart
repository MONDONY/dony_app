import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

part 'team_event.dart';
part 'team_state.dart';

/// Équipe d'une société (« Mon équipe ») : membres, magasins actifs (pour le
/// magasin d'un magasinier), liens d'invitation encore valables ; confirmer,
/// refuser, retirer, changer de magasin, annuler un lien.
///
/// Les magasins et les membres décident de la présence de la fonction : un
/// back qui ne les propose pas ([StoresUnavailableException]) donne
/// [TeamStatus.unavailable], rien n'est affiché ni tracé. Les liens, eux,
/// sont secondaires : une lecture ratée laisse l'équipe s'afficher.
///
/// Vie privée : prénom (ou pseudo) seulement, jamais de téléphone ; aucun
/// prénom, pseudo ni lien dans l'analytics.
class TeamBloc extends Bloc<TeamEvent, TeamState> {
  TeamBloc(this._repository, this._analytics) : super(const TeamState()) {
    // Une seule lecture à la fois, la plus récente gagne (`restartable`) :
    // une relecture lancée après un geste ne doit jamais être écrasée par
    // une lecture plus ancienne qui répondrait après elle.
    on<TeamListRequested>(
      _onListRequested,
      transformer: (events, mapper) => events.switchMap(mapper),
    );
    on<TeamMemberConfirmRequested>(
      (e, emit) => _decide(e.linkId, TeamAction.confirm, emit),
    );
    on<TeamMemberRejectRequested>(
      (e, emit) => _decide(e.linkId, TeamAction.reject, emit),
    );
    on<TeamMemberRemoveRequested>(_onRemoveRequested);
    on<TeamMemberStoreChangeRequested>(_onStoreChangeRequested);
    on<TeamInviteLinkRevokeRequested>(_onRevokeRequested);
  }

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;

  Future<void> _onListRequested(
    TeamListRequested event,
    Emitter<TeamState> emit,
  ) async {
    final reloading = state.status == TeamStatus.loaded;
    // Relecture d'une équipe déjà affichée : pas de retour au chargement.
    if (!reloading && state.status != TeamStatus.loading) {
      emit(const TeamState());
    } else if (reloading && state.refreshError != null) {
      // Un nouvel échec doit pouvoir se signaler de nouveau.
      emit(state.copyWith());
    }
    final members = _settle(_repository.listMembers);
    final stores = event.membersOnly
        ? Future.value(const _Settled<List<StoreModel>>([]))
        : _settle(_repository.listStores);
    final links = event.membersOnly
        ? Future.value(const _Settled<List<ActiveInviteLinkModel>>([]))
        : _settle(_repository.listInviteLinks);
    final m = await members;
    final s = await stores;
    final k = await links;

    final unavailable = [
      m.error,
      s.error,
      k.error,
    ].any((e) => e is StoresUnavailableException);
    if (unavailable) {
      emit(const TeamState(status: TeamStatus.unavailable));
      return;
    }
    final failure = m.error ?? s.error;
    if (failure != null) {
      final error = unwrapDioError(failure);
      if (reloading) {
        // La dernière équipe connue reste ; l'écran peut proposer de
        // réessayer.
        if (event.signalRefreshFailure) {
          emit(state.copyWith(refreshError: error));
        }
      } else {
        emit(TeamState(status: TeamStatus.failure, error: error));
      }
      if (event.trackView) {
        _log(AnalyticsEvents.companyTeamLoadFailed, {
          'error_code': error.code ?? 'unknown',
        });
      }
      return;
    }
    final list = m.value!;
    emit(
      TeamState(
        status: TeamStatus.loaded,
        members: list,
        stores: s.value!,
        // Liens illisibles : ceux déjà connus restent (aucun à la première
        // lecture).
        links: k.value ?? state.links,
      ),
    );
    if (event.trackView) {
      _log(AnalyticsEvents.companyTeamViewed, {
        'count': list.length,
        'pending': list.where((x) => x.isPendingConfirmation).length,
      });
    }
  }

  Future<void> _decide(
    String linkId,
    TeamAction action,
    Emitter<TeamState> emit,
  ) async {
    final member = _member(linkId);
    if (member == null || state.busyId != null) return;
    emit(state.copyWith(busyId: linkId, action: action));
    try {
      if (action == TeamAction.confirm) {
        await _repository.confirmMember(linkId);
      } else {
        await _repository.rejectMember(linkId);
      }
      emit(
        state.copyWith(
          clearBusy: true,
          members: action == TeamAction.confirm
              ? [
                  for (final m in state.members)
                    m.id == linkId ? m.copyWith(status: 'ACCEPTED') : m,
                ]
              : state.members.where((m) => m.id != linkId).toList(),
        ),
      );
      _log(
        action == TeamAction.confirm
            ? AnalyticsEvents.companyTeamMemberConfirmed
            : AnalyticsEvents.companyTeamMemberRejected,
        {'role': _role(member)},
      );
    } catch (e) {
      await _fail(e, action, emit);
    }
  }

  Future<void> _onRemoveRequested(
    TeamMemberRemoveRequested event,
    Emitter<TeamState> emit,
  ) async {
    final member = _member(event.linkId);
    if (member == null || state.busyId != null) return;
    emit(state.copyWith(busyId: event.linkId, action: TeamAction.remove));
    try {
      await _repository.removeMember(event.linkId);
      emit(
        state.copyWith(
          clearBusy: true,
          members: state.members.where((m) => m.id != event.linkId).toList(),
        ),
      );
      _log(AnalyticsEvents.companyTeamMemberRemoved, {
        'role': _role(member),
        'status': member.status.toLowerCase(),
      });
    } catch (e) {
      await _fail(e, TeamAction.remove, emit);
    }
  }

  Future<void> _onStoreChangeRequested(
    TeamMemberStoreChangeRequested event,
    Emitter<TeamState> emit,
  ) async {
    if (_member(event.linkId) == null || state.busyId != null) return;
    emit(state.copyWith(busyId: event.linkId, action: TeamAction.changeStore));
    try {
      final updated = await _repository.changeMemberStore(
        event.linkId,
        event.storeId,
      );
      final storeName =
          updated.storeName ??
          state.stores.where((s) => s.id == event.storeId).firstOrNull?.name;
      emit(
        state.copyWith(
          clearBusy: true,
          members: [
            for (final m in state.members)
              m.id == event.linkId
                  ? m.copyWith(storeId: event.storeId, storeName: storeName)
                  : m,
          ],
        ),
      );
      _log(AnalyticsEvents.companyTeamStoreChanged);
    } catch (e) {
      await _fail(e, TeamAction.changeStore, emit);
    }
  }

  Future<void> _onRevokeRequested(
    TeamInviteLinkRevokeRequested event,
    Emitter<TeamState> emit,
  ) async {
    if (state.busyId != null) return;
    emit(state.copyWith(busyId: event.linkId, action: TeamAction.revokeLink));
    try {
      await _repository.revokeInviteLink(event.linkId);
      emit(
        state.copyWith(
          clearBusy: true,
          links: state.links.where((l) => l.id != event.linkId).toList(),
        ),
      );
      _log(AnalyticsEvents.companyTeamInviteLinkRevoked);
    } catch (e) {
      await _fail(e, TeamAction.revokeLink, emit);
    }
  }

  /// Refus d'un geste : la liste reste, l'erreur est affichée. Un lien déjà
  /// traité ailleurs ou disparu : l'équipe est relue pour se remettre à jour.
  Future<void> _fail(
    Object e,
    TeamAction action,
    Emitter<TeamState> emit,
  ) async {
    if (e is StoresUnavailableException) {
      emit(const TeamState(status: TeamStatus.unavailable));
      return;
    }
    final error = unwrapDioError(e);
    emit(state.copyWith(clearBusy: true, actionError: error));
    _log(AnalyticsEvents.companyTeamActionFailed, {
      'action': action.wire,
      'error_code': error.code ?? 'unknown',
    });
    if (error.code == 'company-member-state' ||
        error.code == 'company-member-not-found') {
      add(const TeamListRequested());
    }
  }

  TeamMemberModel? _member(String linkId) =>
      state.members.where((m) => m.id == linkId).firstOrNull;

  static String _role(TeamMemberModel m) =>
      m.isStorekeeper ? 'storekeeper' : 'traveler';

  void _log(String name, [Map<String, Object>? properties]) {
    unawaited(_analytics.logEvent(name, properties: properties));
  }

  /// Appelle [call] sans jamais lever : le résultat ou l'erreur.
  static Future<_Settled<T>> _settle<T>(Future<T> Function() call) async {
    try {
      return _Settled(await call());
    } catch (e) {
      return _Settled.error(e);
    }
  }
}

class _Settled<T> {
  const _Settled(T this.value) : error = null;
  const _Settled.error(Object this.error) : value = null;

  final T? value;
  final Object? error;
}
