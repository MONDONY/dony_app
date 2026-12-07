import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'external_parcel_share_state.dart';

/// Paramètres de [ExternalParcelShareCubit] pour l'injection (`getIt(param1:)`).
class ExternalParcelShareArgs {
  const ExternalParcelShareArgs(this.parcelId, {required this.arrival});

  final String parcelId;

  /// Vrai : « Prévenir » d'un colis arrivé (message au destinataire). Faux :
  /// juste après l'enregistrement (message à l'expéditeur).
  final bool arrival;
}

/// Feuille de partage d'un colis hors Yadony : lit les messages et liens
/// (`GET /external-parcels/{id}/share`) et mesure le canal choisi par le
/// voyageur. Yadony n'envoie rien : WhatsApp, SMS et copie partent du
/// téléphone du voyageur, par la feuille.
class ExternalParcelShareCubit extends Cubit<ExternalParcelShareState> {
  ExternalParcelShareCubit(
    this._repository,
    this._analytics, {
    required this.parcelId,
    required this.arrival,
  }) : super(const ExternalParcelShareState());

  /// Code du 410 rendu quand le colis est clos depuis trop longtemps : les
  /// contacts ont été effacés.
  static const anonymizedCode = 'external-parcel-anonymized';

  final ExternalParcelRepository _repository;
  final AnalyticsService _analytics;
  final String parcelId;
  final bool arrival;

  /// Lit (ou relit, « Réessayer ») les messages du colis.
  Future<void> load() async {
    if (state.status != ExternalParcelShareStatus.loading) {
      emit(const ExternalParcelShareState());
    }
    try {
      final share = await _repository.share(parcelId);
      if (isClosed) return;
      emit(
        ExternalParcelShareState(
          status: ExternalParcelShareStatus.loaded,
          share: share,
        ),
      );
    } on AppException catch (e) {
      if (isClosed) return;
      if (e.code == anonymizedCode) {
        emit(
          const ExternalParcelShareState(
            status: ExternalParcelShareStatus.gone,
          ),
        );
        return;
      }
      emit(
        ExternalParcelShareState(
          status: ExternalParcelShareStatus.failure,
          error: e,
        ),
      );
    }
  }

  /// Mesure le geste choisi. Jamais le numéro ni le texte du message.
  void shared(ExternalParcelShareChannel channel) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.externalParcelShared,
        properties: {
          'channel': channel.analyticsName,
          'moment': arrival ? 'arrival' : 'creation',
        },
      ),
    );
  }
}
