import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_departures_test_helpers.dart';

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockShopping shopping;
  late ShoppingDestinationMemory memory;
  late ShoppingDeparturesCubit cubit;
  late List<List<Object?>> events;

  /// Villes et tailles demandées au back.
  late List<(String, String?, int)> asked;
  late FutureOr<ShoppingDeparturesPage> Function(String city, int size) answer;

  setUp(() {
    ShoppingTripChoiceStore.clear();
    shopping = _MockShopping();
    final analytics = _MockAnalytics();
    events = [];
    asked = [];
    answer = (_, _) => ShoppingDeparturesPage(departures: [moussa(), fanta()]);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((i) async {
      events.add([i.positionalArguments.first, i.namedArguments[#properties]]);
    });
    when(
      () => shopping.shoppingDepartures(
        arrivalCity: any(named: 'arrivalCity'),
        arrivalCountry: any(named: 'arrivalCountry'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((i) async {
      final city = i.namedArguments[#arrivalCity] as String;
      final size = i.namedArguments[#size] as int;
      asked.add((city, i.namedArguments[#arrivalCountry] as String?, size));
      return answer(city, size);
    });
    memory = ShoppingDestinationMemory();
    cubit = ShoppingDeparturesCubit(shopping, memory, analytics);
  });

  tearDown(() async {
    await cubit.close();
    ShoppingTripChoiceStore.clear();
  });

  Future<void> open() =>
      cubit.load(profileCity: 'Abidjan', profileCountry: 'CI');

  test('ville du profil : le premier départ est choisi d office', () async {
    await open();

    expect(asked, [('Abidjan', 'CI', 50)]);
    expect(cubit.state.status, ShoppingDeparturesStatus.loaded);
    expect(cubit.state.selected?.trip.id, 'moussa');
    expect(ShoppingTripChoiceStore.value?.tripId, 'moussa');
    expect(ShoppingTripChoiceStore.value?.destination, abidjan);
    expect(events, [
      [
        'shopping_departures_viewed',
        {'count': 2, 'travelers': 2},
      ],
    ]);
  });

  test('la dernière ville choisie passe avant celle du profil', () async {
    memory.remember(dakar);
    await open();
    expect(asked.single.$1, 'Dakar');
  });

  test('diaspora en France sans ville choisie : ville à choisir', () async {
    await cubit.load(profileCity: 'Paris', profileCountry: 'FR');
    expect(cubit.state.status, ShoppingDeparturesStatus.needsCity);
    expect(asked, isEmpty);

    await cubit.chooseDestination(abidjan);
    expect(cubit.state.status, ShoppingDeparturesStatus.loaded);
    expect(memory.last, abidjan);
  });

  test('second voyageur touché : boutiques et dates changent sans '
      'rechargement', () async {
    await open();
    cubit.select('fanta', source: ShoppingDepartureSource.list);

    expect(asked, hasLength(1));
    expect(cubit.state.selected?.orderBefore['zara'], DateTime(2027, 1, 10));
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    expect(events.last, [
      'shopping_departure_chosen',
      {'rank': 2, 'source': 'list'},
    ]);

    // Le même, ou un inconnu : rien.
    cubit
      ..select('fanta', source: ShoppingDepartureSource.list)
      ..select('inconnu', source: ShoppingDepartureSource.list);
    expect(
      events.where((e) => e.first == 'shopping_departure_chosen').length,
      1,
    );
  });

  test('personne ne part : état vide, plus aucun voyageur choisi', () async {
    await open();
    answer = (_, _) => ShoppingDeparturesPage(departures: const []);
    await cubit.chooseDestination(
      const ShoppingDestination(city: 'Douala', countryCode: 'CM'),
    );

    expect(cubit.state.status, ShoppingDeparturesStatus.empty);
    expect(ShoppingTripChoiceStore.value, isNull);
    expect(events.last.first, 'shopping_departures_empty');

    cubit.prepareList();
    await cubit.refresh();
    expect(cubit.state.preparing, isTrue);
  });

  test('autre ville : le voyageur est celui de la nouvelle ville, sans '
      'message', () async {
    await open();
    answer = (city, _) => ShoppingDeparturesPage(
      departures: city == 'Dakar' ? [fanta()] : [moussa()],
    );
    await cubit.chooseDestination(dakar);
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    expect(ShoppingTripChoiceStore.value?.destination, dakar);
    expect(cubit.state.goneTraveler, isFalse);
  });

  test('ville du profil sans départ (tapée à la main, « Cocody ») : la ville '
      'est demandée, jamais « personne ne part »', () async {
    answer = (_, _) => ShoppingDeparturesPage(departures: const []);
    await cubit.load(profileCity: 'Cocody', profileCountry: 'CI');
    expect(cubit.state.status, ShoppingDeparturesStatus.needsCity);
    expect(cubit.state.destination, isNull);
    // « Réserver » ne cherche pas non plus vers cette ville-là.
    expect(memory.last, isNull);

    // Choisie dans la liste, la même réponse se dit.
    await cubit.chooseDestination(
      const ShoppingDestination(city: 'Douala', countryCode: 'CM'),
    );
    expect(cubit.state.status, ShoppingDeparturesStatus.empty);
  });

  test('ville sans départ, puis ville servie : le voyageur est celui de la '
      'seconde', () async {
    await open();
    answer = (city, _) => ShoppingDeparturesPage(
      departures: city == 'Dakar' ? [fanta()] : const [],
    );
    await cubit.chooseDestination(
      const ShoppingDestination(city: 'Douala', countryCode: 'CM'),
    );
    expect(ShoppingTripChoiceStore.value, isNull);
    await cubit.chooseDestination(dakar);
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    expect(ShoppingTripChoiceStore.value?.destination, dakar);
    expect(cubit.state.goneTraveler, isFalse);
  });

  test('ville changée puis lecture en échec : le voyageur de l ancienne ville '
      'est oublié', () async {
    await open();
    expect(ShoppingTripChoiceStore.value?.destination, abidjan);
    answer = (_, _) => throw Exception('coupure');
    await cubit.chooseDestination(dakar);
    expect(cubit.state.status, ShoppingDeparturesStatus.unavailable);
    expect(ShoppingTripChoiceStore.value, isNull);
  });

  group('voyageur choisi bien plus loin que le premier départ', () {
    ShoppingDeparture at(int i) => ShoppingDeparture(
      trip: departureTrip('v$i', name: 'V$i'),
      orderBefore: {'zara': DateTime(2026, 12, 27)},
    );

    test('toujours là : gardé, jamais dit « plus disponible »', () async {
      answer = (_, _) => ShoppingDeparturesPage(
        departures: [for (var i = 0; i < 12; i++) at(i)],
      );
      ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(at(11), abidjan));
      await open();
      expect(cubit.state.selectedId, 'v11');
      expect(cubit.state.goneTraveler, isFalse);
      expect(ShoppingTripChoiceStore.value?.tripId, 'v11');
      expect(asked, hasLength(1));
    });

    test('vraiment parti : dit après avoir tout lu', () async {
      answer = (_, _) => ShoppingDeparturesPage(
        departures: [for (var i = 0; i < 12; i++) at(i)],
      );
      ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(moussa(), abidjan));
      await open();
      expect(cubit.state.selectedId, 'v0');
      expect(cubit.state.goneTraveler, isTrue);
    });

    test('liste coupée par le back : jamais affirmé', () async {
      answer = (_, size) => ShoppingDeparturesPage(
        departures: [for (var i = 0; i < size; i++) at(i)],
        hasMore: true,
      );
      ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(moussa(), abidjan));
      await open();
      expect(cubit.state.goneTraveler, isFalse);
    });
  });

  group('un voyageur, plusieurs départs', () {
    test('une seule ligne, et les autres voyageurs restent visibles', () async {
      answer = (_, _) => ShoppingDeparturesPage(
        departures: [
          moussa(),
          for (var i = 0; i < 12; i++)
            moussaLater(id: 'm$i', departure: DateTime(2027, 1, 6 + i)),
          fanta(),
        ],
      );
      await open();
      expect(cubit.state.travelers, hasLength(2));
      expect(cubit.state.visible.map((t) => t.departures.first.trip.id), [
        'moussa',
        'fanta',
      ]);
      expect(cubit.state.visible.first.departures, hasLength(13));
      expect(cubit.state.canShowMore, isFalse);
      expect(events.last, [
        'shopping_departures_viewed',
        {'count': 14, 'travelers': 2},
      ]);
    });

    test('même jour, même ville de départ : une seule date, la moins chère '
        '(première du back), ou celle déjà choisie', () {
      final twin = moussaLater(id: 'twin', departure: DateTime(2027, 1, 5));
      List<String> ids(String? selected) => ShoppingDeparturesState(
        departures: [moussa(), twin, moussaLater()],
        selectedId: selected,
      ).travelers.single.departures.map((d) => d.trip.id).toList();
      expect(ids('moussa'), ['moussa', 'moussa-2']);
      expect(ids('twin'), ['twin', 'moussa-2']);
      expect(ids(null), ['moussa', 'moussa-2']);
    });

    test('même jour depuis une autre ville : deux dates', () {
      final lyon = moussaLater(
        id: 'lyon',
        departure: DateTime(2027, 1, 5),
        departureCity: 'Lyon',
      );
      final traveler = ShoppingDeparturesState(
        departures: [moussa(), lyon],
      ).travelers.single;
      expect(traveler.departures, hasLength(2));
      expect(traveler.sameDayElsewhere(lyon), isTrue);
      expect(traveler.sameDayElsewhere(moussaLater()), isFalse);
    });

    test('autre date touchée : mesurée au rang de son voyageur', () async {
      answer = (_, _) => ShoppingDeparturesPage(
        departures: [fanta(), moussa(), moussaLater()],
      );
      await open();
      cubit.select('moussa-2', source: ShoppingDepartureSource.date);
      expect(ShoppingTripChoiceStore.value?.tripId, 'moussa-2');
      expect(events.last, [
        'shopping_departure_chosen',
        {'rank': 2, 'source': 'date'},
      ]);
    });
  });

  group('accueil d avant après une panne', () {
    test('nouvel essai réussi : les voyageurs arrivent', () async {
      answer = (_, _) => throw Exception('502');
      await open();
      expect(cubit.state.status, ShoppingDeparturesStatus.unavailable);
      final shown = <ShoppingDeparturesStatus>[];
      final sub = cubit.stream.listen((s) => shown.add(s.status));
      answer = (_, _) => ShoppingDeparturesPage(departures: [moussa()]);
      await cubit.retry();
      await pumpEventQueue();
      await sub.cancel();
      expect(cubit.state.selectedId, 'moussa');
      // Jamais d'écran de chargement par-dessus ce que le client lit.
      expect(shown, [ShoppingDeparturesStatus.loaded]);
    });

    test('toujours en panne : rien ne bouge', () async {
      answer = (_, _) => throw Exception('502');
      await open();
      await cubit.retry();
      expect(asked, hasLength(2));
      expect(cubit.state.status, ShoppingDeparturesStatus.unavailable);
    });

    test('ville du profil sans départ : la ville est demandée', () async {
      answer = (_, _) => throw Exception('502');
      await cubit.load(profileCity: 'Cocody', profileCountry: 'CI');
      answer = (_, _) => ShoppingDeparturesPage(departures: const []);
      await cubit.retry();
      expect(cubit.state.status, ShoppingDeparturesStatus.needsCity);
    });

    test('voyageurs déjà affichés : aucun essai', () async {
      await open();
      await cubit.retry();
      expect(asked, hasLength(1));
    });
  });

  test('voyageur changé ailleurs, relecture en échec : l accueil suit le '
      'choix, et l ancien se reprend', () async {
    await open();
    ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(fanta(), abidjan));
    answer = (_, _) => throw Exception('hors ligne');
    await cubit.refresh();
    expect(cubit.state.selectedId, 'fanta');
    cubit.select('moussa', source: ShoppingDepartureSource.list);
    expect(ShoppingTripChoiceStore.value?.tripId, 'moussa');
  });

  test('même ville choisie de nouveau : rien ne se relit', () async {
    await open();
    await cubit.chooseDestination(abidjan);
    expect(asked, hasLength(1));
  });

  test('première lecture en échec : accueil d avant, sans message', () async {
    answer = (_, _) => throw const ServerException('x', 'feature-disabled');
    await open();
    expect(cubit.state.status, ShoppingDeparturesStatus.unavailable);
    expect(events, [
      [
        'shopping_departures_failed',
        {'error_code': 'feature-disabled'},
      ],
    ]);
  });

  test('relecture en échec : ce qui est affiché reste', () async {
    await open();
    answer = (_, _) => throw Exception('coupure');
    await cubit.refresh();
    expect(cubit.state.status, ShoppingDeparturesStatus.loaded);
    expect(cubit.state.departures, hasLength(2));
  });

  test('voyageur choisi toujours là : gardé à la relecture', () async {
    await open();
    cubit.select('fanta', source: ShoppingDepartureSource.list);
    await cubit.refresh();
    expect(cubit.state.selectedId, 'fanta');
    expect(cubit.state.goneTraveler, isFalse);
  });

  test('voyageur choisi devenu complet : le suivant, à dire une '
      'fois', () async {
    await open();
    answer = (_, _) => ShoppingDeparturesPage(departures: [fanta()]);
    await cubit.refresh();

    expect(cubit.state.selectedId, 'fanta');
    expect(cubit.state.goneTraveler, isTrue);
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    cubit.goneAcknowledged();
    expect(cubit.state.goneTraveler, isFalse);
  });

  test('« Voir plus » : tous les voyageurs, sans nouvelle lecture', () async {
    answer = (_, _) => ShoppingDeparturesPage(
      departures: [
        for (var i = 0; i < 15; i++)
          ShoppingDeparture(
            trip: departureTrip('v$i', name: 'V$i'),
            orderBefore: {'zara': DateTime(2026, 12, 27)},
          ),
      ],
    );
    await open();
    expect(cubit.state.visible, hasLength(3));
    expect(cubit.state.canShowMore, isTrue);
    cubit.showMore();
    expect(cubit.state.visible, hasLength(15));
    expect(cubit.state.canShowMore, isFalse);
    expect(asked, hasLength(1));
  });

  test('voyageur choisi au-delà des trois premiers : toujours montré', () {
    final state = ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.loaded,
      departures: [
        for (var i = 0; i < 6; i++)
          ShoppingDeparture(
            trip: departureTrip('v$i'),
            orderBefore: {'zara': DateTime(2026, 12, 27)},
          ),
      ],
      selectedId: 'v5',
    );
    expect(state.visible.map((t) => t.departures.single.trip.id), [
      'v0',
      'v1',
      'v2',
      'v5',
    ]);
  });

  test('boutique en retard : le départ le plus proche qui laisse le temps, '
      'même derrière un voyageur qui reçoit des achats', () {
    final state = ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.loaded,
      departures: [
        ShoppingDeparture(
          trip: departureTrip('awa', departure: DateTime(2027, 3, 10)),
          orderBefore: {'zara': DateTime(2027, 3)},
          receivesShopping: true,
        ),
        ShoppingDeparture(
          trip: departureTrip('moussa', departure: DateTime(2027, 1, 20)),
          orderBefore: {'zara': DateTime(2027, 1, 10)},
        ),
      ],
    );
    final today = DateTime.utc(2026, 12, 23);
    expect(
      state.firstInTimeFor(const ['zara'], today: today)?.trip.id,
      'moussa',
    );
    expect(state.firstInTimeFor(const ['shein'], today: today), isNull);
  });

  test('réponse d une ancienne ville : ignorée', () async {
    final slow = Completer<ShoppingDeparturesPage>();
    answer = (city, _) => city == 'Abidjan'
        ? slow.future
        : ShoppingDeparturesPage(departures: [fanta()]);
    final first = open();
    await cubit.chooseDestination(dakar);
    slow.complete(ShoppingDeparturesPage(departures: [moussa()]));
    await first;
    expect(cubit.state.destination, dakar);
    expect(cubit.state.selectedId, 'fanta');
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
  });

  test('aucune mesure ne porte la ville ni un nom', () async {
    await open();
    cubit.select('fanta', source: ShoppingDepartureSource.lateShop);
    await cubit.chooseDestination(dakar);
    expect(
      events.map((e) => e.first),
      contains('shopping_destination_changed'),
    );
    final text = '$events';
    for (final secret in ['Abidjan', 'Dakar', 'Moussa', 'Fanta', 'moussa']) {
      expect(text, isNot(contains(secret)));
    }
  });
}
