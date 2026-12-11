import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_city.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pilote l'écran courant, la saisie et les champs manquants surlignés du
/// parcours « Publier un trajet » en six écrans.
class TripWizardCubit extends Cubit<TripWizardState> {
  TripWizardCubit(
    this._analytics, {
    required bool isCompany,
    required bool isGpPro,
    TripWizardData initialData = const TripWizardData(),
    DateTime Function()? now,
  }) : _baseline = initialData,
       _now = now ?? DateTime.now,
       super(
         TripWizardState(
           step: TripWizardStep.route,
           data: initialData,
           highlighted: const {},
           attempt: 0,
           isCompany: isCompany,
           isGpPro: isGpPro,
         ),
       );

  /// `null` quand l'analytics n'est pas enregistrée (tests d'écran) : rien
  /// n'est mesuré.
  final AnalyticsService? _analytics;
  final DateTime Function() _now;

  /// Saisie de départ : sert à savoir si le voyageur a changé quelque chose
  /// (confirmation à la sortie).
  TripWizardData _baseline;

  // Derniers drapeaux reçus de l'écran : le surlignage du moyen de paiement
  // se retire quand la saisie le rend valide.
  bool _cardUsable = false;
  bool _mobileMoneyUsable = false;

  // Côtés dont le serveur a figé le magasin (409 `…-store-locked`) : leur
  // adresse ne doit plus bouger, même quand la ville change.
  bool _departureLocked = false;
  bool _arrivalLocked = false;

  /// Le serveur a figé le magasin d'un côté (ou levé le verrou) : l'adresse
  /// de ce côté n'est plus retirée quand sa ville change. Appelé par l'écran
  /// du parcours quand `TripStoresCubit` change.
  void setLockedSides({required bool departure, required bool arrival}) {
    _departureLocked = departure;
    _arrivalLocked = arrival;
  }

  /// La saisie diffère de celle de l'ouverture.
  bool get isDirty => state.data != _baseline;

  /// Ouverture du parcours : `trip_create_started` et le premier écran sont
  /// mesurés une fois, par l'écran qui s'affiche. Les écrans suivants le sont
  /// par [next], [previous], [goTo] et [skipContent].
  void opened() {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStarted,
        properties: const {'flow': 'wizard'},
      ),
    );
    _logStepViewed(state.step);
  }

  /// Remplace la saisie par `change(saisie)`. Retire du surlignage les champs
  /// devenus corrects, sans jamais en ajouter. Tant que la date limite n'a pas
  /// été choisie à la main, elle suit la date et l'heure de départ. Changer la
  /// ville d'un côté retire l'adresse de remise ou de livraison de l'ancienne
  /// ville (la ville de l'adresse, ou son libellé à défaut, ne correspond plus ;
  /// une nouvelle ville vide n'efface rien). Un côté dont le magasin est figé
  /// par le serveur (`setLockedSides`) garde son adresse.
  void update(TripWizardData Function(TripWizardData data) change) {
    final before = state.data;
    var data = change(before);
    if (!data.handoverEdited &&
        (data.departureDate != before.departureDate ||
            data.departureTime != before.departureTime)) {
      final day = data.departureDate;
      data = data.copyWith(
        handoverDeadline: day == null
            ? null
            : defaultHandoverDeadline(
                departureDate: day,
                departureTime: data.departureTime,
                now: _now(),
              ),
      );
    }
    // Une adresse n'appartient qu'à sa ville : quand la ville d'un côté
    // change, l'adresse de l'ancienne ville est retirée.
    final pickup = data.pickup;
    if (!_departureLocked &&
        data.departureCity != before.departureCity &&
        pickup != null &&
        !addressMatchesCity(pickup, data.departureCity)) {
      data = data.copyWith(pickup: null);
    }
    final delivery = data.delivery;
    if (!_arrivalLocked &&
        data.arrivalCity != before.arrivalCity &&
        delivery != null &&
        !addressMatchesCity(delivery, data.arrivalCity)) {
      data = data.copyWith(delivery: null);
    }
    if (data == before) return;
    emit(state.copyWith(data: data, highlighted: _stillMissing(data)));
  }

  /// « Suivant ». Avance si l'écran est complet et renvoie `true`. Sinon reste
  /// sur l'écran, surligne les champs manquants, incrémente `attempt` et
  /// renvoie `false`. Sur le dernier écran, renvoie `true` sans bouger quand
  /// rien ne manque : l'écran lance alors la publication.
  ///
  /// [cardUsable] : le compte de paiement permet la carte. [mobileMoneyUsable] :
  /// un compte mobile money actif dans la devise du trajet.
  bool next({required bool cardUsable, required bool mobileMoneyUsable}) {
    _cardUsable = cardUsable;
    _mobileMoneyUsable = mobileMoneyUsable;
    final step = state.step;
    final missing = missingFieldsFor(
      step,
      state.data,
      cardUsable: cardUsable,
      mobileMoneyUsable: mobileMoneyUsable,
    );
    if (missing.isEmpty) {
      if (step == TripWizardStep.summary) return true;
      _move(TripWizardStep.values[step.index + 1]);
      return true;
    }
    emit(
      state.copyWith(highlighted: missing.toSet(), attempt: state.attempt + 1),
    );
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripStepBlockedMissingFields,
        properties: {
          'step': step.index + 1,
          'count': missing.length,
          'fields': [for (final f in missing) f.name],
          'flow': 'wizard',
        },
      ),
    );
    return false;
  }

  /// Écran précédent, la saisie est gardée. Sans effet sur le premier écran.
  void previous() {
    if (state.step == TripWizardStep.route) return;
    goTo(TripWizardStep.values[state.step.index - 1]);
  }

  /// Saute à un écran (tuile du récapitulatif, retour). Efface les
  /// surlignages.
  void goTo(TripWizardStep step) {
    if (step == state.step) {
      if (state.highlighted.isNotEmpty) {
        emit(state.copyWith(highlighted: const {}));
      }
      return;
    }
    _move(step);
  }

  /// « Passer » sur l'écran des contenus : la saisie est gardée, on va au
  /// récapitulatif.
  void skipContent() {
    if (state.step != TripWizardStep.content) return;
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStepSkipped,
        properties: {'step': TripWizardStep.content.index + 1},
      ),
    );
    _move(TripWizardStep.summary);
  }

  /// Reprend un brouillon, un modèle ou une saisie enregistrée : la saisie
  /// devient la référence (rien n'a « changé ») et l'on se place sur [step].
  void restore(TripWizardData data, TripWizardStep step) {
    _baseline = data;
    final changed = step != state.step;
    emit(state.copyWith(data: data, step: step, highlighted: const {}));
    if (changed) _logStepViewed(step);
  }

  void _move(TripWizardStep step) {
    emit(state.copyWith(step: step, highlighted: const {}));
    _logStepViewed(step);
  }

  Set<TripWizardField> _stillMissing(TripWizardData data) {
    if (state.highlighted.isEmpty) return state.highlighted;
    final missing = missingFieldsFor(
      state.step,
      data,
      cardUsable: _cardUsable,
      mobileMoneyUsable: _mobileMoneyUsable,
    ).toSet();
    return state.highlighted.intersection(missing);
  }

  void _logStepViewed(TripWizardStep step) {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.tripCreateStepViewed,
        properties: {
          'step': step.index + 1,
          'company': state.isCompany,
          'gp_pro': state.isGpPro,
        },
      ),
    );
  }
}
