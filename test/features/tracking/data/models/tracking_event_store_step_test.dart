import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Étape d'un magasin (T6) : `step` porte le vrai type (`STORE_ARRIVAL`),
/// `eventType` reste l'ancien nom (`TRANSIT`) pour les apps déjà installées.
void main() {
  Map<String, dynamic> json({Map<String, dynamic> extra = const {}}) => {
    'id': 'ev-1',
    'bidId': 'bid-1',
    'eventType': 'TRANSIT',
    'scannedAt': '2026-12-01T10:00:00',
    'createdAt': '2026-12-01T10:00:00',
    ...extra,
  };

  test('tracking_event_model_parses_actor_and_store', () {
    final event = TrackingEventModel.fromJson(
      json(
        extra: {
          'step': 'STORE_ARRIVAL',
          'stepLabel': 'Arrivé au magasin · Magasin de Dakar',
          'actorName': 'Awa N.',
          'storeName': 'Magasin de Dakar',
        },
      ),
    );

    expect(event.eventType, 'TRANSIT');
    expect(event.step, 'STORE_ARRIVAL');
    expect(event.stepType, 'STORE_ARRIVAL');
    expect(event.serverStepLabel, 'Arrivé au magasin · Magasin de Dakar');
    expect(event.actorName, 'Awa N.');
    expect(event.storeName, 'Magasin de Dakar');
  });

  test('ancien back : champs absents, étape lue dans eventType', () {
    final event = TrackingEventModel.fromJson(json());

    expect(event.step, isNull);
    expect(event.stepType, 'TRANSIT');
    expect(event.serverStepLabel, isNull);
    expect(event.actorName, isNull);
    expect(event.storeName, isNull);
  });

  test('unknown_step_value_does_not_crash', () {
    final event = TrackingEventModel.fromJson(
      json(extra: {'step': 'FUTURE_STEP', 'stepLabel': null, 'actorName': 3}),
    );

    expect(event.stepType, 'FUTURE_STEP');
    expect(event.serverStepLabel, isNull);
    // Valeur d'un type inattendu : ignorée plutôt que de casser la lecture.
    expect(event.actorName, isNull);
  });
}
