import 'dart:async';

import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'external_parcel_claim_state.dart';

/// Rattache un colis hors Yadony au compte de l'expéditeur ou du destinataire
/// (`POST /me/external-parcels/claim`), par le numéro saisi dans Suivi ou par
/// le jeton d'un lien de suivi.
///
/// Fourni par l'écran Suivi (`SuiviScreen`) : le panneau « Suivre un colis »
/// y montre la proposition et le résultat, et l'ouverture de Suivi depuis un
/// lien appelle [claimToken].
///
/// Le serveur ne révèle rien avant le rattachement : tous les refus sont un
/// 403 `external-parcel-not-yours`. Ce cubit n'expose donc ni trajet ni
/// résumé tant que le colis n'est pas rattaché.
class ExternalParcelClaimCubit extends Cubit<ExternalParcelClaimState> {
  ExternalParcelClaimCubit(this._repository, this._analytics, this._refresh)
    : super(const ExternalParcelClaimState());

  final ExternalParcelRepository _repository;
  final AnalyticsService _analytics;

  /// Mes colis se relit sur ce signal (le colis rattaché y apparaît).
  final EnvoisRefreshNotifier _refresh;

  /// Code du 403 posé par le serveur sur tous les refus de rattachement.
  static const notYoursCode = 'external-parcel-not-yours';

  /// Un numéro de suivi saisi n'a pas été retrouvé : propose de l'ajouter.
  void offer(String number) {
    if (isClosed || state.status == ExternalParcelClaimStatus.claiming) return;
    emit(
      ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.offered,
        number: number,
      ),
    );
  }

  /// Efface la proposition ou le refus (saisie modifiée). Un colis rattaché,
  /// ou un rattachement en cours, reste affiché.
  void clear() {
    if (isClosed) return;
    switch (state.status) {
      case ExternalParcelClaimStatus.idle:
      case ExternalParcelClaimStatus.claimed:
      case ExternalParcelClaimStatus.claiming:
        return;
      case ExternalParcelClaimStatus.offered:
      case ExternalParcelClaimStatus.notYours:
      case ExternalParcelClaimStatus.tooMany:
      case ExternalParcelClaimStatus.unavailable:
      case ExternalParcelClaimStatus.failure:
        emit(const ExternalParcelClaimState());
    }
  }

  /// Nouvelle recherche : tout résultat précédent, colis rattaché compris,
  /// quitte l'écran. Un rattachement en cours n'est pas interrompu.
  void reset() {
    if (isClosed ||
        state.status == ExternalParcelClaimStatus.idle ||
        state.status == ExternalParcelClaimStatus.claiming) {
      return;
    }
    emit(const ExternalParcelClaimState());
  }

  /// Rattachement par le numéro saisi (« DON-… », le serveur normalise la
  /// casse et les espaces).
  Future<void> claimNumber(String number) {
    final trimmed = number.trim();
    return _claim(
      via: ExternalParcelClaimVia.number,
      number: trimmed,
      empty: trimmed.isEmpty,
      call: () => _repository.claimByNumber(trimmed),
    );
  }

  /// Rattachement par le jeton du lien de suivi.
  Future<void> claimToken(String token) {
    final trimmed = token.trim();
    return _claim(
      via: ExternalParcelClaimVia.link,
      empty: trimmed.isEmpty,
      call: () => _repository.claimByToken(trimmed),
    );
  }

  Future<void> _claim({
    required ExternalParcelClaimVia via,
    required bool empty,
    required Future<MyExternalParcel> Function() call,
    String? number,
  }) async {
    if (empty ||
        isClosed ||
        state.status == ExternalParcelClaimStatus.claiming) {
      return;
    }
    emit(
      ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.claiming,
        number: number,
        via: via,
      ),
    );
    try {
      final parcel = await call();
      // Rattaché côté serveur : la mesure et la relecture de Mes colis ne
      // dépendent pas de la vie de l'écran.
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelClaimed,
          properties: {'via': via.analyticsName},
        ),
      );
      _refresh.requestRefresh();
      if (isClosed) return;
      emit(
        ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claimed,
          number: number,
          via: via,
          parcel: parcel,
        ),
      );
    } on AppException catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelClaimFailed,
          properties: {
            'error_code': e.code ?? 'unknown',
            'via': via.analyticsName,
          },
        ),
      );
      if (isClosed) return;
      final status = switch (e) {
        ForbiddenException(code: notYoursCode) =>
          ExternalParcelClaimStatus.notYours,
        RateLimitException() => ExternalParcelClaimStatus.tooMany,
        NotFoundException() => ExternalParcelClaimStatus.unavailable,
        _ => ExternalParcelClaimStatus.failure,
      };
      emit(
        ExternalParcelClaimState(
          status: status,
          number: number,
          via: via,
          error: status == ExternalParcelClaimStatus.failure ? e : null,
        ),
      );
    }
  }
}
