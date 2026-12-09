import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/features/vitrine/data/repositories/vitrine_repository.dart';
import 'package:dony/features/vitrine/data/tagline_rules.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class MyVitrineState extends Equatable {
  const MyVitrineState();

  @override
  List<Object?> get props => [];
}

class MyVitrineLoading extends MyVitrineState {
  const MyVitrineLoading();
}

/// Serveur sans « Ma vitrine » : l'écran dit « Bientôt disponible ».
class MyVitrineUnavailable extends MyVitrineState {
  const MyVitrineUnavailable();
}

/// Compte qui n'est (plus) GP Pro : 403 `vitrine-gp-pro-only`.
class MyVitrineNotGpPro extends MyVitrineState {
  const MyVitrineNotGpPro();
}

class MyVitrineFailed extends MyVitrineState {
  const MyVitrineFailed(this.error);
  final Object error;

  @override
  List<Object?> get props => [error];
}

class MyVitrineLoaded extends MyVitrineState {
  const MyVitrineLoaded(this.vitrine);
  final MyVitrine vitrine;

  @override
  List<Object?> get props => [vitrine];
}

/// Issue de l'enregistrement de la phrase d'accroche.
enum TaglineSave { saved, tooLong, contact, failed }

/// « Ma vitrine » du GP Pro connecté : affiche de couverture et phrase.
class MyVitrineCubit extends Cubit<MyVitrineState> {
  MyVitrineCubit(this._repository, this._analytics)
    : super(const MyVitrineLoading());

  final VitrineRepository _repository;
  final AnalyticsService _analytics;

  Future<void> load() async {
    emit(const MyVitrineLoading());
    try {
      final vitrine = await _repository.get();
      if (!isClosed) emit(MyVitrineLoaded(vitrine));
    } on VitrineUnavailableException {
      if (!isClosed) emit(const MyVitrineUnavailable());
    } catch (e) {
      if (isClosed) return;
      emit(
        _code(e) == 'vitrine-gp-pro-only'
            ? const MyVitrineNotGpPro()
            : MyVitrineFailed(e),
      );
    }
  }

  /// Relit sans repasser par l'écran de chargement (tirer pour recharger,
  /// retour dans l'app, notification) ; un échec garde ce qui est affiché.
  Future<void> refresh() async {
    try {
      final vitrine = await _repository.get();
      if (!isClosed) emit(MyVitrineLoaded(vitrine));
    } catch (_) {
      // Relecture de confort : l'état affiché reste valable.
    }
  }

  /// Envoie l'affiche à vérifier. Faux en cas d'échec : l'écran le dit et
  /// garde la photo pour un nouvel essai.
  Future<bool> submitPoster(String filePath, double focalY) async {
    try {
      final vitrine = await _repository.uploadPoster(filePath, focalY);
      if (!isClosed) emit(MyVitrineLoaded(vitrine));
      unawaited(_analytics.logEvent(AnalyticsEvents.vitrinePosterSubmitted));
      return true;
    } catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.vitrinePosterSubmitFailed,
          properties: {'error_code': _code(e)},
        ),
      );
      return false;
    }
  }

  Future<TaglineSave> saveTagline(String value) async {
    switch (TaglineRules.check(value)) {
      case TaglineIssue.tooLong:
        return TaglineSave.tooLong;
      case TaglineIssue.contact:
        return TaglineSave.contact;
      case TaglineIssue.none:
        break;
    }
    try {
      final vitrine = await _repository.setTagline(value);
      if (!isClosed) emit(MyVitrineLoaded(vitrine));
      unawaited(_analytics.logEvent(AnalyticsEvents.vitrineTaglineSaved));
      return TaglineSave.saved;
    } catch (e) {
      final code = _code(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.vitrineTaglineSaveFailed,
          properties: {'error_code': code},
        ),
      );
      return switch (code) {
        'vitrine-tagline-contact' => TaglineSave.contact,
        'vitrine-tagline-too-long' => TaglineSave.tooLong,
        _ => TaglineSave.failed,
      };
    }
  }

  static String _code(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['code'] is String) return data['code'] as String;
      final status = e.response?.statusCode;
      if (status != null) return 'http-$status';
    }
    return 'unknown';
  }
}
