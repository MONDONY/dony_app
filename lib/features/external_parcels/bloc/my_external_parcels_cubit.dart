import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'my_external_parcels_state.dart';

/// Colis hors Yadony rattachés au compte (expéditeur ou destinataire), pour
/// l'écran Mes colis (`/envois`).
///
/// Lecture silencieuse : le drapeau éteint (404) donne l'état « indisponible »,
/// une panne garde la dernière liste, et dans les deux cas Mes colis reste tel
/// qu'avant, sans message. Seule la mesure garde la trace d'une panne.
class MyExternalParcelsCubit extends Cubit<MyExternalParcelsState> {
  MyExternalParcelsCubit(this._repository, this._analytics)
    : super(const MyExternalParcelsState());

  final ExternalParcelRepository _repository;
  final AnalyticsService _analytics;

  bool _loading = false;
  bool _again = false;
  bool _againForced = false;

  /// Lit (ou relit) la liste. Une relecture garde la dernière liste pendant
  /// le chargement et en cas d'échec. Une demande reçue pendant une lecture
  /// n'en lance pas une seconde en parallèle : la lecture en cours est
  /// refaite une fois à sa fin, pour ne jamais garder une liste plus ancienne
  /// que la dernière demande.
  ///
  /// Une fois la fonction « indisponible » (404), les relectures
  /// automatiques (ouverture, retour au premier plan, push) ne rappellent pas
  /// le serveur : le drapeau ne change pas en cours de session. [force] (tirer
  /// pour rafraîchir) relit quand même.
  Future<void> load({bool force = false}) async {
    if (isClosed) return;
    if (state.isUnavailable && !force) return;
    if (_loading) {
      _again = true;
      _againForced = _againForced || force;
      return;
    }
    _loading = true;
    try {
      do {
        _again = false;
        _againForced = false;
        await _read();
      } while (_again && !isClosed && (!state.isUnavailable || _againForced));
    } finally {
      _loading = false;
    }
  }

  Future<void> _read() async {
    try {
      final parcels = await _repository.mine();
      if (isClosed) return;
      emit(
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: parcels,
        ),
      );
    } on NotFoundException {
      if (isClosed) return;
      emit(
        const MyExternalParcelsState(
          status: MyExternalParcelsStatus.unavailable,
        ),
      );
    } on AppException catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelListFailed,
          properties: {'error_code': e.code ?? 'unknown'},
        ),
      );
      if (isClosed) return;
      emit(
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.failure,
          parcels: state.parcels,
        ),
      );
    }
  }

  /// Ajoute un colis tout juste rattaché (le même `id` est remplacé, jamais
  /// doublé), sans attendre la relecture de la liste.
  void add(MyExternalParcel parcel) {
    final parcels = [...state.parcels];
    final i = parcels.indexWhere((p) => p.id == parcel.id);
    if (i >= 0) {
      parcels[i] = parcel;
    } else {
      parcels.add(parcel);
    }
    emit(
      MyExternalParcelsState(
        status: MyExternalParcelsStatus.loaded,
        parcels: parcels,
      ),
    );
  }

  /// Vue d'intention : la feuille de détail s'ouvre. Rôle et statut
  /// seulement.
  void trackDetailOpened(MyExternalParcel parcel) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.externalParcelDetailOpened,
      properties: {'role': parcel.role.name, 'status': parcel.status.wire},
    ),
  );

  /// « Ouvrir le suivi » touché ; [opened] : le navigateur s'est ouvert.
  void trackTrackingOpened(MyExternalParcel parcel, {required bool opened}) =>
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelTrackingOpened,
          properties: {'role': parcel.role.name, 'opened': opened},
        ),
      );
}
