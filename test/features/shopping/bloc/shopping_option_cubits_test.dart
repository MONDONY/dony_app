import 'dart:async';

import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_option_form_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/domain/reception_address_input.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_consent_test_helpers.dart';
import '../../../helpers/shopping_option_test_helpers.dart';

const _typed = NewReceptionAddress(
  label: 'Chez moi',
  street: '3 rue Neuve',
  extra: null,
  postalCode: '69001',
  city: 'Lyon',
  country: 'FR',
);

const _created = PickupAddress(
  id: 'addr-9',
  label: 'Chez moi',
  street: '3 rue Neuve',
  postalCode: '69001',
  city: 'Lyon',
  country: 'FR',
  isDefault: false,
);

void main() {
  late ShoppingOptionFakes fakes;

  setUp(() async {
    await getIt.reset();
    fakes = registerShoppingOptionFakes();
    when(() => fakes.addresses.create(any())).thenAnswer((_) async => _created);
  });

  tearDown(() => getIt.reset());

  Map<String, Object> logged(String event) =>
      verify(
            () => fakes.analytics.logEvent(
              event,
              properties: captureAny(named: 'properties'),
            ),
          ).captured.single
          as Map<String, Object>;

  void neverLogged(String event) => verifyNever(
    () => fakes.analytics.logEvent(event, properties: any(named: 'properties')),
  );

  group('ShoppingTripOptionCubit', () {
    test('lit une fois par trajet, puis suit le réglage enregistré', () async {
      when(
        () => fakes.shopping.tripOption('t1'),
      ).thenAnswer((_) async => readyShoppingOption);
      final cubit = getIt<ShoppingTripOptionCubit>();
      await cubit.load('t1');
      await cubit.load('t1');
      expect(cubit.state, readyShoppingOption);
      verify(() => fakes.shopping.tripOption('t1')).called(1);

      cubit.saved(readyShoppingOption.withEnabled(enabled: false));
      expect(cubit.state?.enabled, isFalse);
      await cubit.close();
    });

    test(
      'back sans la route, panne, trajet inconnu : rien, sans erreur',
      () async {
        when(
          () => fakes.shopping.tripOption(any()),
        ).thenThrow(const NotFoundException());
        final cubit = getIt<ShoppingTripOptionCubit>();
        await cubit.load('');
        verifyNever(() => fakes.shopping.tripOption(any()));
        await cubit.load('t1');
        expect(cubit.state, isNull);
        await cubit.close();
      },
    );

    test('relue : l\'adresse a quitté le carnet', () async {
      when(
        () => fakes.shopping.tripOption('t1'),
      ).thenAnswer((_) async => readyShoppingOption);
      final cubit = getIt<ShoppingTripOptionCubit>();
      await cubit.refresh();
      verifyNever(() => fakes.shopping.tripOption(any()));
      await cubit.load('t1');
      when(
        () => fakes.shopping.tripOption('t1'),
      ).thenAnswer((_) async => const TripShoppingOption(enabled: true));
      await cubit.refresh();
      expect(cubit.state?.ready, isFalse);
      await cubit.close();
    });

    test('écran quitté pendant la lecture : rien n\'est émis', () async {
      final answer = Completer<TripShoppingOption>();
      when(
        () => fakes.shopping.tripOption('t1'),
      ).thenAnswer((_) => answer.future);
      final cubit = getIt<ShoppingTripOptionCubit>();
      final loading = cubit.load('t1');
      await cubit.close();
      answer.complete(readyShoppingOption);
      await loading;
      expect(cubit.state, isNull);
    });
  });

  group('ShoppingOptionFormCubit', () {
    test('trajet, adresse du carnet : enregistrée et mesurée, sans adresse '
        'ni nom', () async {
      final cubit = getIt<ShoppingOptionFormCubit>();
      await cubit.enable(
        tripId: 't1',
        address: const SavedReceptionAddress(consentHomeAddress),
        recipientName: 'Moussa Koné',
        maxKg: 5,
      );
      expect(
        (cubit.state as ShoppingOptionFormSaved).option,
        readyShoppingOption,
      );
      verifyNever(() => fakes.addresses.create(any()));
      expect(logged(AnalyticsEvents.shoppingTripOptionSaved), {
        'enabled': true,
        'max_kg': 5.0,
        'source': 'trip',
      });
      await cubit.close();
    });

    test(
      'numéro à appeler : enregistré avec le réglage, jamais mesuré',
      () async {
        final cubit = getIt<ShoppingOptionFormCubit>();
        await cubit.enable(
          tripId: 't1',
          address: const SavedReceptionAddress(consentHomeAddress),
          recipientName: 'Moussa Koné',
          phone: '+33612345678',
          maxKg: 5,
        );
        final option = (cubit.state as ShoppingOptionFormSaved).option;
        expect(option.phone, '+33612345678');
        expect(
          '${logged(AnalyticsEvents.shoppingTripOptionSaved)}',
          isNot(contains('612345678')),
        );
        await cubit.close();
      },
    );

    test('nouvelle adresse : ajoutée au carnet une seule fois, même après un '
        'premier échec', () async {
      var calls = 0;
      when(() => fakes.shopping.saveTripOption('t1', any())).thenAnswer((
        i,
      ) async {
        if (calls++ == 0) throw const NetworkException('x', code: 'OFFLINE');
        return i.positionalArguments[1] as TripShoppingOption;
      });
      final cubit = getIt<ShoppingOptionFormCubit>();
      Future<void> enable() => cubit.enable(
        tripId: 't1',
        address: _typed,
        recipientName: 'Moussa Koné',
        maxKg: 3,
      );
      await enable();
      expect(cubit.state, isA<ShoppingOptionFormFailed>());
      expect(logged(AnalyticsEvents.shoppingTripOptionFailed), {
        'error_code': 'OFFLINE',
        'source': 'trip',
      });
      await enable();
      final option = (cubit.state as ShoppingOptionFormSaved).option;
      expect(option.pickupAddressId, 'addr-9');
      expect(option.address?.street, '3 rue Neuve');
      final sent =
          verify(() => fakes.addresses.create(captureAny())).captured.single
              as Map<String, dynamic>;
      expect(sent, {
        'label': 'Chez moi',
        'street': '3 rue Neuve',
        'postalCode': '69001',
        'city': 'Lyon',
        'country': 'FR',
        'isDefault': false,
      });
      await cubit.close();
    });

    test('publication en cours : rien ne part au serveur, rien n\'est mesuré '
        'comme enregistré', () async {
      final cubit = getIt<ShoppingOptionFormCubit>();
      await cubit.enable(
        tripId: null,
        address: const SavedReceptionAddress(consentHomeAddress),
        recipientName: 'Moussa Koné',
        maxKg: 5,
      );
      expect(cubit.state, isA<ShoppingOptionFormSaved>());
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
      neverLogged(AnalyticsEvents.shoppingTripOptionSaved);
      await cubit.close();
    });

    test('éteindre garde le réglage', () async {
      final cubit = getIt<ShoppingOptionFormCubit>();
      await cubit.disable(tripId: 't1', current: readyShoppingOption);
      final option = (cubit.state as ShoppingOptionFormSaved).option;
      expect(option.enabled, isFalse);
      expect(option.pickupAddressId, 'addr-1');
      expect(logged(AnalyticsEvents.shoppingTripOptionSaved), {
        'enabled': false,
        'source': 'trip',
      });
      await cubit.close();
    });

    test('double appui : un seul enregistrement', () async {
      final answer = Completer<TripShoppingOption>();
      when(
        () => fakes.shopping.saveTripOption('t1', any()),
      ).thenAnswer((_) => answer.future);
      final cubit = getIt<ShoppingOptionFormCubit>();
      final first = cubit.disable(tripId: 't1', current: readyShoppingOption);
      final second = cubit.disable(tripId: 't1', current: readyShoppingOption);
      answer.complete(readyShoppingOption.withEnabled(enabled: false));
      await Future.wait([first, second]);
      verify(() => fakes.shopping.saveTripOption('t1', any())).called(1);
      await cubit.close();
    });
  });

  group('ShoppingOptionDraftCubit', () {
    test('dernier réglage repris', () async {
      when(
        () => fakes.shopping.lastTripOption(),
      ).thenAnswer((_) async => readyShoppingOption);
      final cubit = getIt<ShoppingOptionDraftCubit>();
      await cubit.load();
      expect(cubit.state, readyShoppingOption);
      await cubit.close();
    });

    test('jamais réglée : proposée éteinte', () async {
      when(() => fakes.shopping.lastTripOption()).thenAnswer((_) async => null);
      final cubit = getIt<ShoppingOptionDraftCubit>();
      await cubit.load();
      expect(cubit.state?.enabled, isFalse);
      expect(cubit.state?.complete, isFalse);
      await cubit.close();
    });

    test('adresse supprimée depuis : reprise éteinte, jamais allumée à '
        'moitié', () async {
      when(() => fakes.shopping.lastTripOption()).thenAnswer(
        (_) async => const TripShoppingOption(
          enabled: true,
          maxKg: 5,
          recipientName: 'Moussa Koné',
        ),
      );
      final cubit = getIt<ShoppingOptionDraftCubit>();
      await cubit.load();
      expect(cubit.state?.enabled, isFalse);
      await cubit.close();
    });

    test('back sans la route : rien à proposer', () async {
      when(
        () => fakes.shopping.lastTripOption(),
      ).thenThrow(const NotFoundException());
      final cubit = getIt<ShoppingOptionDraftCubit>();
      await cubit.load();
      expect(cubit.state, isNull);
      expect(await cubit.applyTo('t1'), isTrue);
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
      await cubit.close();
    });

    test(
      'trajet créé : l\'option part avec lui, mesurée à la publication',
      () async {
        final cubit = getIt<ShoppingOptionDraftCubit>()
          ..changed(readyShoppingOption);
        expect(await cubit.applyTo('t1'), isTrue);
        verify(
          () => fakes.shopping.saveTripOption('t1', readyShoppingOption),
        ).called(1);
        expect(logged(AnalyticsEvents.shoppingTripOptionSaved), {
          'enabled': true,
          'max_kg': 5.0,
          'source': 'publish',
        });
        await cubit.close();
      },
    );

    test('éteinte : rien ne part', () async {
      final cubit = getIt<ShoppingOptionDraftCubit>()
        ..changed(readyShoppingOption.withEnabled(enabled: false));
      expect(await cubit.applyTo('t1'), isTrue);
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
      await cubit.close();
    });

    test('éteinte alors que le dernier réglage était allumé : retenu pour le '
        'trajet suivant, un échec se tait', () async {
      when(
        () => fakes.shopping.lastTripOption(),
      ).thenAnswer((_) async => readyShoppingOption);
      final cubit = getIt<ShoppingOptionDraftCubit>();
      await cubit.load();
      cubit.changed(readyShoppingOption.withEnabled(enabled: false));
      expect(await cubit.applyTo('t1'), isTrue);
      final sent =
          verify(
                () => fakes.shopping.saveTripOption('t1', captureAny()),
              ).captured.single
              as TripShoppingOption;
      expect(sent.toRequest(), {'enabled': false});

      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenThrow(const OfflineException());
      expect(await cubit.applyTo('t1'), isTrue);
      await cubit.close();
    });

    test(
      'pendant l\'envoi : l\'écran sait qu\'il ne faut pas quitter',
      () async {
        final answer = Completer<TripShoppingOption>();
        when(
          () => fakes.shopping.saveTripOption(any(), any()),
        ).thenAnswer((_) => answer.future);
        final cubit = getIt<ShoppingOptionDraftCubit>()
          ..changed(readyShoppingOption);
        expect(cubit.applying, isFalse);
        final applied = cubit.applyTo('t1');
        expect(cubit.applying, isTrue);
        answer.complete(readyShoppingOption);
        await applied;
        expect(cubit.applying, isFalse);
        await cubit.close();
      },
    );

    test('refus du back : faux, mesuré avec le code', () async {
      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenThrow(const ConflictException('x', code: 'shopping-option-locked'));
      final cubit = getIt<ShoppingOptionDraftCubit>()
        ..changed(readyShoppingOption);
      expect(await cubit.applyTo('t1'), isFalse);
      expect(logged(AnalyticsEvents.shoppingTripOptionFailed), {
        'error_code': 'shopping-option-locked',
        'source': 'publish',
      });
      await cubit.close();
    });

    test('réseau muet : l\'écran de succès n\'attend pas plus de 6 s', () {
      fakeAsync((async) {
        when(
          () => fakes.shopping.saveTripOption(any(), any()),
        ).thenAnswer((_) => Completer<TripShoppingOption>().future);
        final cubit = getIt<ShoppingOptionDraftCubit>()
          ..changed(readyShoppingOption);
        bool? applied;
        unawaited(cubit.applyTo('t1').then((ok) => applied = ok));
        async.elapse(const Duration(seconds: 5));
        expect(applied, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(applied, isFalse);
        unawaited(cubit.close());
      });
    });
  });

  test('les adresses saisies ne se lisent pas dans un journal', () {
    expect('$_typed', isNot(contains('Neuve')));
    expect(
      '${const SavedReceptionAddress(consentHomeAddress)}',
      isNot(contains('Pyrénées')),
    );
  });
}
