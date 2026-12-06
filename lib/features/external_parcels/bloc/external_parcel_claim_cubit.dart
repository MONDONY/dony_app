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
/// Fourni par l'écran Suivi (`SuiviScreen`) : un 404 de la recherche sur un
/// numéro `DON-…` lance [claimNumber] sans rien proposer (fonction éteinte :
/// rien de nouveau à l'écran), le panneau « Suivre un colis » montre le
/// résultat, et l'ouverture de Suivi depuis un lien appelle [claimToken].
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

  /// Efface le refus ou la panne (saisie modifiée). Un colis rattaché,
  /// ou un rattachement en cours, reste affiché.
  void clear() {
    if (isClosed) return;
    switch (state.status) {
      case ExternalParcelClaimStatus.idle:
      case ExternalParcelClaimStatus.claimed:
      case ExternalParcelClaimStatus.claiming:
        return;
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
        // Back sans la route : l'intercepteur rend un 405 en NetworkException
        // de code '405', traité comme un 404.
        NetworkException(code: '405') => // i18n-ignore : code HTTP comparé
        ExternalParcelClaimStatus.unavailable,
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
