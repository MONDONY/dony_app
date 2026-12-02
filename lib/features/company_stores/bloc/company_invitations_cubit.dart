import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CompanyInvitationsStatus {
  /// Pas encore lu.
  initial,

  /// Invitations lues (éventuellement aucune).
  loaded,

  /// Back sans la route ou lecture en échec : rien ne s'affiche.
  hidden,
}

/// Dernière réponse donnée (message à afficher).
enum CompanyInvitationAnswer { accepted, refused }

class CompanyInvitationsState extends Equatable {
  const CompanyInvitationsState({
    this.status = CompanyInvitationsStatus.initial,
    this.invitations = const [],
    this.busyId,
    this.answered,
    this.answerId = 0,
    this.error,
    this.errorId = 0,
  });

  final CompanyInvitationsStatus status;
  final List<CompanyInvitationModel> invitations;

  /// Invitation dont la réponse part.
  final String? busyId;

  final CompanyInvitationAnswer? answered;

  /// Change à chaque réponse acceptée par le serveur.
  final int answerId;

  final AppException? error;

  /// Change à chaque réponse refusée par le serveur.
  final int errorId;

  int get count => invitations.length;

  bool get hasPending =>
      status == CompanyInvitationsStatus.loaded && invitations.isNotEmpty;

  CompanyInvitationModel? byId(String linkId) {
    for (final i in invitations) {
      if (i.linkId == linkId) return i;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    status,
    invitations,
    busyId,
    answered,
    answerId,
    error,
    errorId,
  ];
}

/// Invitations par pseudo reçues (écran 10) : bannière de Moi, écran des
/// invitations et feuille « Accepter » / « Refuser ».
///
/// Silencieux : back ancien (404) ou lecture en échec, rien ne s'affiche et
/// Moi reste comme avant.
class CompanyInvitationsCubit extends Cubit<CompanyInvitationsState> {
  CompanyInvitationsCubit(this._repository, this._analytics)
    : super(const CompanyInvitationsState());

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;
  bool _bannerTracked = false;

  @override
  void emit(CompanyInvitationsState state) {
    if (!isClosed) super.emit(state);
  }

  /// Lit les invitations. [trackBanner] : la bannière de Moi est mesurée
  /// une fois quand une invitation attend.
  Future<void> load({bool trackBanner = false}) async {
    try {
      final invitations = await _repository.listInvitations();
      emit(
        CompanyInvitationsState(
          status: CompanyInvitationsStatus.loaded,
          invitations: invitations,
          answered: state.answered,
          answerId: state.answerId,
          error: state.error,
          errorId: state.errorId,
        ),
      );
      if (trackBanner && invitations.isNotEmpty && !_bannerTracked) {
        _bannerTracked = true;
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.companyInvitationBannerShown,
            properties: {'count': invitations.length},
          ),
        );
      }
    } catch (_) {
      // Une liste déjà affichée reste ; sinon rien n'apparaît.
      if (state.status != CompanyInvitationsStatus.loaded) {
        emit(
          const CompanyInvitationsState(
            status: CompanyInvitationsStatus.hidden,
          ),
        );
      }
    }
  }

  /// « Accepter » ([accept] vrai) ou « Refuser ».
  Future<void> answer(String linkId, {required bool accept}) async {
    if (state.busyId != null) return;
    final invitation = state.byId(linkId);
    final role = (invitation?.isStorekeeper ?? false)
        ? 'storekeeper'
        : 'traveler';
    emit(_copy(busyId: () => linkId));
    try {
      if (accept) {
        await _repository.acceptInvitation(linkId);
      } else {
        await _repository.refuseInvitation(linkId);
      }
      emit(
        CompanyInvitationsState(
          status: state.status,
          invitations: [
            for (final i in state.invitations)
              if (i.linkId != linkId) i,
          ],
          answered: accept
              ? CompanyInvitationAnswer.accepted
              : CompanyInvitationAnswer.refused,
          answerId: state.answerId + 1,
          error: state.error,
          errorId: state.errorId,
        ),
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyInvitationAnswered,
          properties: {'answer': accept ? 'accepted' : 'refused', 'role': role},
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      emit(
        CompanyInvitationsState(
          status: state.status,
          invitations: state.invitations,
          answered: state.answered,
          answerId: state.answerId,
          error: error,
          errorId: state.errorId + 1,
        ),
      );
      // Invitation déjà traitée ou retirée ailleurs : la liste est relue.
      if (error.code == 'company-member-state' ||
          error.code == 'company-member-not-found') {
        await load();
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyInvitationAnswerFailed,
          properties: {
            'action': accept ? 'accept' : 'refuse',
            'error_code': error.code ?? 'unknown',
          },
        ),
      );
    }
  }

  CompanyInvitationsState _copy({String? Function()? busyId}) =>
      CompanyInvitationsState(
        status: state.status,
        invitations: state.invitations,
        busyId: busyId != null ? busyId() : state.busyId,
        answered: state.answered,
        answerId: state.answerId,
        error: state.error,
        errorId: state.errorId,
      );
}
