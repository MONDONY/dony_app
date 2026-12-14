import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/bloc/create_bid_wizard_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAnalyticsService extends Mock implements AnalyticsService {}

void main() {
  late MockAnalyticsService analytics;
  const complete = CreateBidSnapshot.complete();

  setUp(() {
    analytics = MockAnalyticsService();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  group('next', () {
    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'écran complet : avance et logue step_viewed',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) => expect(c.next(complete), isTrue),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {},
          attempt: 0,
        ),
      ],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateStepViewed,
            properties: {'step': 2},
          ),
        ).called(1);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: any(named: 'properties'),
          ),
        );
      },
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'écran incomplet : reste, surligne, incrémente attempt, logue chaque champ',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) => expect(c.next(complete.copyWith(weightKg: 0)), isFalse),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.weight,
          highlighted: {CreateBidField.weight},
          attempt: 1,
        ),
      ],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: {'step': 1, 'field': 'weight'},
          ),
        ).called(1);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateStepViewed,
            properties: any(named: 'properties'),
          ),
        );
      },
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'plusieurs champs manquants : tous surlignés, un événement chacun',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.parcel,
        highlighted: {},
        attempt: 0,
      ),
      act: (c) => c.next(complete.copyWith(readyPhotos: 0, contents: {})),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {CreateBidField.photo, CreateBidField.content},
          attempt: 1,
        ),
      ],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: {'step': 2, 'field': 'photo'},
          ),
        ).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: {'step': 2, 'field': 'content'},
          ),
        ).called(1);
      },
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'deux refus de suite : attempt passe à 2 même avec les mêmes champs',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) {
        c.next(complete.copyWith(weightKg: 0));
        c.next(complete.copyWith(weightKg: 0));
      },
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.weight,
          highlighted: {CreateBidField.weight},
          attempt: 1,
        ),
        const CreateBidWizardState(
          step: CreateBidStep.weight,
          highlighted: {CreateBidField.weight},
          attempt: 2,
        ),
      ],
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'depuis le récapitulatif : ne fait rien et renvoie false',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.summary,
        highlighted: {},
        attempt: 0,
      ),
      act: (c) => expect(c.next(complete), isFalse),
      expect: () => <CreateBidWizardState>[],
      verify: (_) => verifyZeroInteractions(analytics),
    );
  });

  group('previous', () {
    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'sur l\'écran poids : ne change rien',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) => c.previous(),
      expect: () => <CreateBidWizardState>[],
      verify: (_) => verifyZeroInteractions(analytics),
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'recule d\'un écran, vide highlighted, logue step_viewed',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.recipient,
        highlighted: {CreateBidField.customs},
        attempt: 2,
      ),
      act: (c) => c.previous(),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {},
          attempt: 2,
        ),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.bidCreateStepViewed,
          properties: {'step': 2},
        ),
      ).called(1),
    );
  });

  group('goTo', () {
    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'vide highlighted et laisse attempt inchangé',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.recipient,
        highlighted: {CreateBidField.recipientName, CreateBidField.customs},
        attempt: 3,
      ),
      act: (c) => c.goTo(CreateBidStep.summary),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.summary,
          highlighted: {},
          attempt: 3,
        ),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.bidCreateStepViewed,
          properties: {'step': 4},
        ),
      ).called(1),
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'même écran : n\'envoie pas de nouvelle vue d\'écran',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.parcel,
        highlighted: {CreateBidField.photo},
        attempt: 1,
      ),
      act: (c) => c.goTo(CreateBidStep.parcel),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {},
          attempt: 1,
        ),
      ],
      verify: (_) => verifyZeroInteractions(analytics),
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'avec des champs à signaler (refus du serveur) : surlignés, attempt '
      'incrémenté, aucune mesure de champ manquant',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.summary,
        highlighted: {},
        attempt: 1,
      ),
      act: (c) => c.goTo(
        CreateBidStep.parcel,
        highlighted: const {CreateBidField.cartProof},
      ),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {CreateBidField.cartProof},
          attempt: 2,
        ),
      ],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateStepViewed,
            properties: {'step': 2},
          ),
        ).called(1);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: any(named: 'properties'),
          ),
        );
      },
    );
  });

  group('refresh', () {
    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'retire un champ rempli sans en ajouter de nouveau',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.recipient,
        highlighted: {CreateBidField.recipientName, CreateBidField.customs},
        attempt: 1,
      ),
      act: (c) => c.refresh(complete.copyWith(customsAccepted: false)),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.recipient,
          highlighted: {CreateBidField.customs},
          attempt: 1,
        ),
      ],
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'rien de surligné : n\'émet rien, même si un champ manque',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) => c.refresh(complete.copyWith(weightKg: 0)),
      expect: () => <CreateBidWizardState>[],
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'rien ne change : n\'émet rien',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.weight,
        highlighted: {CreateBidField.weight},
        attempt: 1,
      ),
      act: (c) => c.refresh(complete.copyWith(weightKg: 0)),
      expect: () => <CreateBidWizardState>[],
    );
  });

  test('état initial : écran poids, rien de surligné', () {
    final cubit = CreateBidWizardCubit(analytics);
    expect(
      cubit.state,
      const CreateBidWizardState(
        step: CreateBidStep.weight,
        highlighted: {},
        attempt: 0,
      ),
    );
    cubit.close();
  });

  group('opened', () {
    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'logue step_viewed {step: 1} sans changer d\'état',
      build: () => CreateBidWizardCubit(analytics),
      act: (c) => c.opened(),
      expect: () => <CreateBidWizardState>[],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateStepViewed,
            properties: {'step': 1},
          ),
        ).called(1);
      },
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'sans analytics : avance sans rien mesurer',
      build: () => CreateBidWizardCubit(null),
      act: (c) {
        c.opened();
        expect(c.next(complete), isTrue);
        c.next(const CreateBidSnapshot.empty());
      },
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {},
          attempt: 0,
        ),
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {CreateBidField.photo, CreateBidField.content},
          attempt: 1,
        ),
      ],
    );
  });

  group('achat en ligne', () {
    final shoppingMissing = complete.copyWith(
      isShopping: true,
      readyPhotos: 0,
      merchantName: '',
      deliveryDate: DateTime(2026, 12, 15),
      cartCapturePath: null,
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'écran 2 sans boutique ni capture : reste, surligne, logue les champs',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.parcel,
        highlighted: {},
        attempt: 0,
      ),
      act: (c) => expect(c.next(shoppingMissing), isFalse),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {CreateBidField.merchant, CreateBidField.cartProof},
          attempt: 1,
        ),
      ],
      verify: (_) {
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: {'step': 2, 'field': 'merchant'},
          ),
        ).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.bidCreateMissingField,
            properties: {'step': 2, 'field': 'cartProof'},
          ),
        ).called(1);
      },
    );

    blocTest<CreateBidWizardCubit, CreateBidWizardState>(
      'retour au colis ordinaire : les champs d\'achat ne sont plus surlignés',
      build: () => CreateBidWizardCubit(analytics),
      seed: () => const CreateBidWizardState(
        step: CreateBidStep.parcel,
        highlighted: {CreateBidField.merchant, CreateBidField.cartProof},
        attempt: 1,
      ),
      act: (c) => c.refresh(
        shoppingMissing.copyWith(isShopping: false, readyPhotos: 1),
      ),
      expect: () => [
        const CreateBidWizardState(
          step: CreateBidStep.parcel,
          highlighted: {},
          attempt: 1,
        ),
      ],
    );
  });
}
