import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// État du parcours « Faire une demande » en quatre écrans.
class CreateBidWizardState extends Equatable {
  const CreateBidWizardState({
    required this.step,
    required this.highlighted,
    required this.attempt,
  });

  /// Écran affiché.
  final CreateBidStep step;

  /// Champs à marquer en erreur sur l'écran affiché.
  final Set<CreateBidField> highlighted;

  /// Nombre de « Continuer » refusés depuis l'ouverture. Change à chaque refus,
  /// même si les champs sont les mêmes : l'écran s'en sert pour défiler de
  /// nouveau vers le premier champ manquant.
  final int attempt;

  @override
  List<Object?> get props => [step, highlighted, attempt];
}

/// Pilote l'écran courant et les champs manquants surlignés. Les valeurs
/// saisies restent dans l'écran : le cubit les reçoit en [CreateBidSnapshot].
class CreateBidWizardCubit extends Cubit<CreateBidWizardState> {
  CreateBidWizardCubit(this._analytics)
    : super(
        const CreateBidWizardState(
          step: CreateBidStep.weight,
          highlighted: {},
          attempt: 0,
        ),
      );

  /// `null` quand l'analytics n'est pas enregistrée (tests d'écran) : rien
  /// n'est mesuré.
  final AnalyticsService? _analytics;

  /// Ouverture du parcours : le premier écran est mesuré une fois, par
  /// l'écran qui l'affiche. Les écrans suivants le sont par [next],
  /// [previous] et [goTo].
  void opened() => _logStepViewed(state.step);

  /// « Continuer ». Avance si l'écran est complet et renvoie `true`. Sinon
  /// reste sur l'écran, surligne les champs manquants, incrémente `attempt`
  /// et renvoie `false`. Sans effet sur le récapitulatif (dernier écran).
  bool next(CreateBidSnapshot snapshot) {
    final step = state.step;
    if (step == CreateBidStep.summary) return false;

    final missing = missingFieldsFor(step, snapshot);
    if (missing.isEmpty) {
      final target = CreateBidStep.values[step.index + 1];
      emit(
        CreateBidWizardState(
          step: target,
          highlighted: const {},
          attempt: state.attempt,
        ),
      );
      _logStepViewed(target);
      return true;
    }

    emit(
      CreateBidWizardState(
        step: step,
        highlighted: missing.toSet(),
        attempt: state.attempt + 1,
      ),
    );
    for (final field in missing) {
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.bidCreateMissingField,
          properties: {'step': step.index + 1, 'field': field.name},
        ),
      );
    }
    return false;
  }

  /// Écran précédent. Sans effet sur le premier écran.
  void previous() {
    if (state.step == CreateBidStep.weight) return;
    goTo(CreateBidStep.values[state.step.index - 1]);
  }

  /// Saute à un écran (carte du récapitulatif, retour). Efface les
  /// surlignages, ou pose [highlighted] : un refus du serveur ramène à un
  /// écran avec le champ à corriger déjà signalé (`attempt` incrémenté pour
  /// y défiler). Ce n'est pas un « Continuer » refusé : aucune mesure de
  /// champ manquant.
  void goTo(CreateBidStep step, {Set<CreateBidField> highlighted = const {}}) {
    final changed = step != state.step;
    emit(
      CreateBidWizardState(
        step: step,
        highlighted: highlighted,
        attempt: highlighted.isEmpty ? state.attempt : state.attempt + 1,
      ),
    );
    if (changed) _logStepViewed(step);
  }

  /// À appeler quand l'utilisateur modifie un champ : retire du surlignage les
  /// champs désormais remplis, sans jamais en ajouter de nouveau.
  void refresh(CreateBidSnapshot snapshot) {
    if (state.highlighted.isEmpty) return;
    final stillMissing = missingFieldsFor(state.step, snapshot).toSet();
    final next = state.highlighted.intersection(stillMissing);
    if (next.length == state.highlighted.length) return;
    emit(
      CreateBidWizardState(
        step: state.step,
        highlighted: next,
        attempt: state.attempt,
      ),
    );
  }

  void _logStepViewed(CreateBidStep step) {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.bidCreateStepViewed,
        properties: {'step': step.index + 1},
      ),
    );
  }
}
