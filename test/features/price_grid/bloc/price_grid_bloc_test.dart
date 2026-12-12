import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class MockPriceGridRepository extends Mock implements PriceGridRepository {}

const _item1 = PriceGridItemModel(
  id: 'uuid-1',
  label: 'Valise cabine',
  unitPriceNet: 10.0,
  unitPriceDisplay: 11.20,
  position: 0,
);

const _item2 = PriceGridItemModel(
  id: 'uuid-2',
  label: 'Sac à dos 50L',
  unitPriceNet: 15.0,
  unitPriceDisplay: 16.80,
  position: 1,
);

PriceGridItemAddRequested add(String label, double price) =>
    PriceGridItemAddRequested(label: label, unitPriceNet: price);

void main() {
  late MockPriceGridRepository repository;
  late MockAnalyticsBackend backend;
  late AnalyticsService analytics;

  setUp(() {
    repository = MockPriceGridRepository();
    backend = MockAnalyticsBackend();
    analytics = makeEnabledAnalytics(backend)..onConfigured();
  });

  group('PriceGridBloc', () {
    test('initial state is PriceGridInitial', () {
      expect(
        PriceGridBloc(repository, analytics).state,
        isA<PriceGridInitial>(),
      );
    });

    blocTest<PriceGridBloc, PriceGridState>(
      'PriceGridLoadRequested emits Loading then Loaded',
      build: () {
        when(
          () => repository.getItems(),
        ).thenAnswer((_) async => [_item1, _item2]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(const PriceGridLoadRequested()),
      expect: () => [
        isA<PriceGridLoading>(),
        isA<PriceGridLoaded>().having((s) => s.items, 'items', [
          _item1,
          _item2,
        ]),
      ],
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'PriceGridLoadRequested emits Error when repository throws',
      build: () {
        when(() => repository.getItems()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/price-grid'),
            type: DioExceptionType.connectionError,
          ),
        );
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(const PriceGridLoadRequested()),
      expect: () => [
        isA<PriceGridLoading>(),
        // Verrouille unwrapDioError : une DioException connectionError
        // devient une OfflineException, pas une erreur non typée.
        isA<PriceGridError>().having(
          (s) => s.error,
          'error',
          isA<OfflineException>(),
        ),
      ],
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'PriceGridItemAddRequested recharge la grille sans état de chargement',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(
          () => repository.getItems(),
        ).thenAnswer((_) async => [_item1, _item2]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(
        const PriceGridItemAddRequested(
          label: 'Valise cabine',
          unitPriceNet: 10.0,
        ),
      ),
      // Aucun PriceGridLoading : la grille doit rester à l'écran pendant
      // l'aller-retour, sinon elle disparaît à chaque ajout.
      expect: () => [
        isA<PriceGridLoaded>().having((s) => s.items, 'items', [
          _item1,
          _item2,
        ]),
      ],
      verify: (_) => verify(
        () => repository.addItem(label: 'Valise cabine', unitPriceNet: 10.0),
      ).called(1),
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout dans une grille vide → price_grid_item_added et price_grid_created',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([]),
      act: (b) => b.add(
        const PriceGridItemAddRequested(label: 'Valise', unitPriceNet: 10.0),
      ),
      expect: () => [isA<PriceGridLoaded>()],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, any()),
        ).called(1);
        verify(
          () => backend.capture(AnalyticsEvents.priceGridCreated, any()),
        ).called(1);
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout avec source : price_grid_item_added porte source et catalog_key',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(
        const PriceGridItemAddRequested(
          label: 'Sac 10 kg',
          unitPriceNet: 35.0,
          source: 'catalog',
          catalogKey: 'bag10',
        ),
      ),
      expect: () => [isA<PriceGridLoaded>()],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, {
            'source': 'catalog',
            'catalog_key': 'bag10',
          }),
        ).called(1);
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout avec source sans clé : pas de catalog_key',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(
        const PriceGridItemAddRequested(
          label: 'Vélo',
          unitPriceNet: 30.0,
          source: 'custom',
        ),
      ),
      expect: () => [isA<PriceGridLoaded>()],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, {
            'source': 'custom',
          }),
        ).called(1);
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout sans source : aucune propriété',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(
        const PriceGridItemAddRequested(label: 'Valise', unitPriceNet: 10.0),
      ),
      expect: () => [isA<PriceGridLoaded>()],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, null),
        ).called(1);
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout dans une grille déjà remplie → pas de price_grid_created',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item2);
        when(
          () => repository.getItems(),
        ).thenAnswer((_) async => [_item1, _item2]);
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([_item1]),
      act: (b) => b.add(
        const PriceGridItemAddRequested(label: 'Sac', unitPriceNet: 15.0),
      ),
      expect: () => [isA<PriceGridLoaded>()],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, any()),
        ).called(1);
        verifyNever(
          () => backend.capture(AnalyticsEvents.priceGridCreated, any()),
        );
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout en échec → aucun event',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/price-grid'),
            type: DioExceptionType.connectionError,
          ),
        );
        when(() => repository.getItems()).thenAnswer((_) async => []);
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([]),
      act: (b) => b.add(
        const PriceGridItemAddRequested(label: 'Valise', unitPriceNet: 10.0),
      ),
      expect: () => [isA<PriceGridError>(), const PriceGridLoaded([])],
      verify: (_) {
        verifyNever(() => backend.capture(any(), any()));
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'PriceGridItemUpdateRequested recharge la grille sans état de chargement',
      build: () {
        when(
          () => repository.updateItem(
            itemId: any(named: 'itemId'),
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item1);
        when(
          () => repository.getItems(),
        ).thenAnswer((_) async => [_item1, _item2]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(
        const PriceGridItemUpdateRequested(
          itemId: 'uuid-1',
          label: 'Valise 23kg',
          unitPriceNet: 20.0,
        ),
      ),
      expect: () => [
        isA<PriceGridLoaded>().having((s) => s.items, 'items', [
          _item1,
          _item2,
        ]),
      ],
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'PriceGridItemDeleteRequested recharge la grille sans état de chargement',
      build: () {
        when(() => repository.deleteItem(any())).thenAnswer((_) async {});
        when(() => repository.getItems()).thenAnswer((_) async => [_item2]);
        return PriceGridBloc(repository, analytics);
      },
      act: (b) => b.add(const PriceGridItemDeleteRequested('uuid-1')),
      expect: () => [
        isA<PriceGridLoaded>().having((s) => s.items, 'items', [_item2]),
      ],
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'une suppression refusée : message, puis la grille relue',
      build: () {
        when(() => repository.deleteItem(any())).thenThrow(Exception('réseau'));
        when(
          () => repository.getItems(),
        ).thenAnswer((_) async => [_item1, _item2]);
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([_item1, _item2]),
      act: (b) => b.add(const PriceGridItemDeleteRequested('uuid-1')),
      expect: () => [
        isA<PriceGridError>(),
        // L'erreur déclenche le message, puis la grille du serveur revient :
        // il n'a rien supprimé.
        isA<PriceGridLoaded>().having((s) => s.items, 'items', [
          _item1,
          _item2,
        ]),
      ],
      verify: (_) => verify(() => repository.getItems()).called(1),
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'refus puis relecture impossible : la liste d\'avant revient',
      build: () {
        when(() => repository.deleteItem(any())).thenThrow(Exception('réseau'));
        when(() => repository.getItems()).thenThrow(Exception('réseau'));
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([_item1, _item2]),
      act: (b) => b.add(const PriceGridItemDeleteRequested('uuid-1')),
      expect: () => [
        isA<PriceGridError>(),
        const PriceGridLoaded([_item1, _item2]),
      ],
    );

    test(
      'un ajout réussi pendant une suppression refusée reste affiché',
      () async {
        final addGate = Completer<void>();
        final deleteGate = Completer<void>();
        var server = [_item1];
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async {
          await addGate.future;
          server = [_item1, _item2];
          return _item2;
        });
        when(() => repository.deleteItem(any())).thenAnswer((_) async {
          await deleteGate.future;
          throw Exception('refus');
        });
        when(() => repository.getItems()).thenAnswer((_) async => server);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);
        bloc.add(const PriceGridLoadRequested());
        await pumpEventQueue();

        // La suppression part la première : la liste d'avant, pour elle, n'a
        // pas encore l'article ajouté.
        bloc
          ..add(const PriceGridItemDeleteRequested('uuid-1'))
          ..add(
            const PriceGridItemAddRequested(label: 'Sac', unitPriceNet: 15),
          );
        await pumpEventQueue();
        addGate.complete();
        await pumpEventQueue();
        expect(bloc.state, const PriceGridLoaded([_item1, _item2]));

        deleteGate.complete();
        await pumpEventQueue();
        expect(bloc.state, const PriceGridLoaded([_item1, _item2]));
      },
    );

    blocTest<PriceGridBloc, PriceGridState>(
      'ajout enregistré mais relecture impossible : message, liste d\'avant, '
      'ajout compté',
      build: () {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async => _item2);
        when(() => repository.getItems()).thenThrow(Exception('réseau'));
        return PriceGridBloc(repository, analytics);
      },
      seed: () => const PriceGridLoaded([_item1]),
      act: (b) => b.add(
        const PriceGridItemAddRequested(label: 'Sac', unitPriceNet: 15.0),
      ),
      expect: () => [
        isA<PriceGridError>(),
        const PriceGridLoaded([_item1]),
      ],
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.priceGridItemAdded, any()),
      ).called(1),
    );

    group('whenIdle', () {
      void stubAdd(Future<PriceGridItemModel> Function() answer) {
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) => answer());
      }

      const add = PriceGridItemAddRequested(
        label: 'Valise 23 kg',
        unitPriceNet: 150,
      );

      test('immédiat sans action en cours, et réussi', () async {
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        await expectLater(bloc.whenIdle(), completion(isTrue));
      });

      test('attend la fin d\'un ajout réussi, rend true', () async {
        final gate = Completer<void>();
        stubAdd(() async {
          await gate.future;
          return _item1;
        });
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        bloc.add(add);
        await pumpEventQueue();
        bool? result;
        unawaited(bloc.whenIdle().then((ok) => result = ok));
        await pumpEventQueue();
        expect(result, isNull, reason: 'l\'ajout n\'a pas encore répondu');

        gate.complete();
        await pumpEventQueue();
        expect(result, isTrue);
        expect(bloc.state, const PriceGridLoaded([_item1]));
      });

      test('attend la fin d\'un ajout, même en échec, rend false', () async {
        final gate = Completer<void>();
        stubAdd(() async {
          await gate.future;
          throw Exception('refus');
        });
        when(() => repository.getItems()).thenAnswer((_) async => []);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        bloc.add(add);
        await pumpEventQueue();
        bool? result;
        unawaited(bloc.whenIdle().then((ok) => result = ok));
        await pumpEventQueue();
        expect(result, isNull);

        gate.complete();
        await pumpEventQueue();
        // Un refus du serveur ne doit jamais laisser « Terminé » bloqué ; il
        // le garde sur la vitrine.
        expect(result, isFalse);
        expect(bloc.state, const PriceGridLoaded([]));
      });

      test('attend la dernière de deux actions en cours', () async {
        final first = Completer<void>();
        final second = Completer<void>();
        var calls = 0;
        stubAdd(() async {
          calls++;
          await (calls == 1 ? first.future : second.future);
          return _item1;
        });
        when(
          () => repository.deleteItem(any()),
        ).thenAnswer((_) => second.future);
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        bloc
          ..add(add)
          ..add(const PriceGridItemDeleteRequested('uuid-2'));
        await pumpEventQueue();
        var idle = false;
        unawaited(bloc.whenIdle().then((_) => idle = true));

        first.complete();
        await pumpEventQueue();
        expect(idle, isFalse, reason: 'la suppression est encore en cours');

        second.complete();
        await pumpEventQueue();
        expect(idle, isTrue);
      });

      test('un échec dans le cycle rend false même si l\'autre action '
          'réussit ; le cycle suivant repart à true', () async {
        final addGate = Completer<void>();
        final deleteGate = Completer<void>();
        stubAdd(() async {
          await addGate.future;
          return _item1;
        });
        when(() => repository.deleteItem(any())).thenAnswer((_) async {
          await deleteGate.future;
          throw Exception('refus');
        });
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        bloc
          ..add(add)
          ..add(const PriceGridItemDeleteRequested('uuid-2'));
        await pumpEventQueue();
        final cycle = bloc.whenIdle();
        deleteGate.complete();
        await pumpEventQueue();
        addGate.complete();
        expect(await cycle, isFalse);

        // Cycle suivant, attendu pendant qu'il tourne : l'échec d'avant ne
        // compte plus.
        final nextGate = Completer<void>();
        when(
          () => repository.deleteItem(any()),
        ).thenAnswer((_) => nextGate.future);
        bloc.add(const PriceGridItemDeleteRequested('uuid-1'));
        await pumpEventQueue();
        final next = bloc.whenIdle();
        nextGate.complete();
        expect(await next, isTrue);
      });

      test('se rouvre pour une action suivante', () async {
        var gate = Completer<void>();
        stubAdd(() async {
          await gate.future;
          return _item1;
        });
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);

        // Premier cycle : whenIdle crée son attente pendant l'ajout.
        bloc.add(add);
        await pumpEventQueue();
        var firstIdle = false;
        unawaited(bloc.whenIdle().then((_) => firstIdle = true));
        await pumpEventQueue();
        expect(firstIdle, isFalse);
        gate.complete();
        await pumpEventQueue();
        expect(firstIdle, isTrue);

        // Second cycle : une nouvelle attente, jamais celle, déjà terminée,
        // du premier.
        gate = Completer<void>();
        bloc.add(add);
        await pumpEventQueue();
        var secondIdle = false;
        unawaited(bloc.whenIdle().then((_) => secondIdle = true));
        await pumpEventQueue();
        expect(secondIdle, isFalse);

        gate.complete();
        await pumpEventQueue();
        expect(secondIdle, isTrue);
      });
    });

    group('saving', () {
      test('vrai pendant l\'action, faux après, même en échec', () async {
        final gate = Completer<void>();
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async {
          await gate.future;
          throw Exception('refus');
        });
        when(() => repository.getItems()).thenAnswer((_) async => []);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);
        final seen = <bool>[];
        bloc.saving.addListener(() => seen.add(bloc.saving.value));

        expect(bloc.saving.value, isFalse);
        bloc.add(
          const PriceGridItemAddRequested(label: 'Sac', unitPriceNet: 15),
        );
        await pumpEventQueue();
        expect(bloc.saving.value, isTrue);

        gate.complete();
        await pumpEventQueue();
        expect(bloc.saving.value, isFalse);
        expect(seen, [true, false]);
      });

      test('bloc fermé pendant une action : aucune erreur à sa fin', () async {
        final gate = Completer<void>();
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async {
          await gate.future;
          return _item1;
        });
        when(() => repository.getItems()).thenAnswer((_) async => [_item1]);
        final bloc = PriceGridBloc(repository, analytics);

        bloc.add(
          const PriceGridItemAddRequested(label: 'Sac', unitPriceNet: 15),
        );
        await pumpEventQueue();
        final idle = bloc.whenIdle();
        await bloc.close();

        gate.complete();
        await expectLater(idle, completion(isTrue));
      });
    });

    group('jamais deux articles du même nom', () {
      const saved = PriceGridItemModel(
        id: 'a1',
        label: 'Valise 23 kg',
        unitPriceNet: 150,
        unitPriceDisplay: 157.5,
        position: 0,
      );
      const repriced = PriceGridItemModel(
        id: 'a1',
        label: 'Valise 23 kg',
        unitPriceNet: 160,
        unitPriceDisplay: 168,
        position: 0,
      );

      void stubUpdate() => when(
        () => repository.updateItem(
          itemId: any(named: 'itemId'),
          label: any(named: 'label'),
          unitPriceNet: any(named: 'unitPriceNet'),
        ),
      ).thenAnswer((_) async => repriced);

      blocTest<PriceGridBloc, PriceGridState>(
        'libellé d\'un article enregistré : mise à jour au nouveau prix, '
        'aucun ajout ni event',
        build: () {
          stubUpdate();
          when(() => repository.getItems()).thenAnswer((_) async => [repriced]);
          return PriceGridBloc(repository, analytics);
        },
        seed: () => const PriceGridLoaded([saved]),
        act: (b) => b.add(
          const PriceGridItemAddRequested(
            label: 'valise 23KG',
            unitPriceNet: 160,
            source: 'catalog',
            catalogKey: 'suitcase23',
          ),
        ),
        expect: () => [
          const PriceGridLoaded([repriced]),
        ],
        verify: (_) {
          // Le libellé enregistré est gardé, seul le prix change.
          verify(
            () => repository.updateItem(
              itemId: 'a1',
              label: 'Valise 23 kg',
              unitPriceNet: 160,
            ),
          ).called(1);
          verifyNever(
            () => repository.addItem(
              label: any(named: 'label'),
              unitPriceNet: any(named: 'unitPriceNet'),
            ),
          );
          verifyNever(() => backend.capture(any(), any()));
        },
      );

      test('même libellé pendant un ajout en cours : attend sa fin, puis '
          'met à jour l\'article créé', () async {
        final gate = Completer<void>();
        var server = <PriceGridItemModel>[];
        when(
          () => repository.addItem(
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async {
          await gate.future;
          server = [saved];
          return saved;
        });
        when(
          () => repository.updateItem(
            itemId: any(named: 'itemId'),
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        ).thenAnswer((_) async {
          server = [repriced];
          return repriced;
        });
        when(() => repository.getItems()).thenAnswer((_) async => server);
        final bloc = PriceGridBloc(repository, analytics);
        addTearDown(bloc.close);
        bloc.add(const PriceGridLoadRequested());
        await pumpEventQueue();

        const first = PriceGridItemAddRequested(
          label: 'Valise 23 kg',
          unitPriceNet: 150,
          source: 'catalog',
          catalogKey: 'suitcase23',
        );
        const second = PriceGridItemAddRequested(
          label: 'Valise 23 kg',
          unitPriceNet: 160,
          source: 'catalog',
          catalogKey: 'suitcase23',
        );
        bloc.add(first);
        await pumpEventQueue();
        // La carte est encore « à prendre » : le voyageur la retouche.
        bloc.add(second);
        await pumpEventQueue();
        verifyNever(
          () => repository.updateItem(
            itemId: any(named: 'itemId'),
            label: any(named: 'label'),
            unitPriceNet: any(named: 'unitPriceNet'),
          ),
        );

        final idle = bloc.whenIdle();
        gate.complete();
        expect(await idle, isTrue);

        verify(
          () => repository.addItem(label: 'Valise 23 kg', unitPriceNet: 150),
        ).called(1);
        verify(
          () => repository.updateItem(
            itemId: 'a1',
            label: 'Valise 23 kg',
            unitPriceNet: 160,
          ),
        ).called(1);
        expect(bloc.state, const PriceGridLoaded([repriced]));
        // Une seule vraie création, donc une seule mesure.
        verify(
          () => backend.capture(AnalyticsEvents.priceGridItemAdded, any()),
        ).called(1);
        verify(
          () => backend.capture(AnalyticsEvents.priceGridCreated, any()),
        ).called(1);
      });

      test(
        'premier ajout refusé : celui qui attendait crée l\'article',
        () async {
          final gate = Completer<void>();
          var calls = 0;
          when(
            () => repository.addItem(
              label: any(named: 'label'),
              unitPriceNet: any(named: 'unitPriceNet'),
            ),
          ).thenAnswer((_) async {
            if (++calls == 1) {
              await gate.future;
              throw Exception('refus');
            }
            return saved;
          });
          when(() => repository.getItems()).thenAnswer(
            (_) async => calls < 2 ? <PriceGridItemModel>[] : [saved],
          );
          final bloc = PriceGridBloc(repository, analytics);
          addTearDown(bloc.close);
          bloc.add(const PriceGridLoadRequested());
          await pumpEventQueue();

          bloc
            ..add(add('Valise 23 kg', 150))
            ..add(add('Valise 23 kg', 160));
          await pumpEventQueue();
          final idle = bloc.whenIdle();
          gate.complete();

          expect(await idle, isFalse, reason: 'le premier ajout a échoué');
          verify(
            () => repository.addItem(label: 'Valise 23 kg', unitPriceNet: 160),
          ).called(1);
          verifyNever(
            () => repository.updateItem(
              itemId: any(named: 'itemId'),
              label: any(named: 'label'),
              unitPriceNet: any(named: 'unitPriceNet'),
            ),
          );
          expect(bloc.state, const PriceGridLoaded([saved]));
        },
      );
    });

    group('prix de la route (grille vide)', () {
      const suggestions = [
        PriceGridSuggestion(label: 'Valise cabine', unitPriceNet: 10),
        PriceGridSuggestion(label: 'Sac à dos 50L', unitPriceNet: 15),
      ];

      blocTest<PriceGridBloc, PriceGridState>(
        'ajoute chaque article, relit une fois, compte la création',
        build: () {
          when(
            () => repository.addItem(
              label: any(named: 'label'),
              unitPriceNet: any(named: 'unitPriceNet'),
            ),
          ).thenAnswer((_) async => _item1);
          when(
            () => repository.getItems(),
          ).thenAnswer((_) async => [_item1, _item2]);
          return PriceGridBloc(repository, analytics);
        },
        seed: () => const PriceGridLoaded([]),
        act: (b) => b.add(const PriceGridSuggestionsAddRequested(suggestions)),
        expect: () => [
          isA<PriceGridLoaded>().having((s) => s.items, 'items', [
            _item1,
            _item2,
          ]),
        ],
        verify: (_) {
          verify(
            () => repository.addItem(label: 'Valise cabine', unitPriceNet: 10),
          ).called(1);
          verify(
            () => repository.addItem(label: 'Sac à dos 50L', unitPriceNet: 15),
          ).called(1);
          verify(() => repository.getItems()).called(1);
          verify(
            () => backend.capture(
              AnalyticsEvents.priceGridItemAdded,
              any(that: containsPair('source', 'route_suggestion')),
            ),
          ).called(2);
          verify(
            () => backend.capture(AnalyticsEvents.priceGridCreated, any()),
          ).called(1);
        },
      );

      blocTest<PriceGridBloc, PriceGridState>(
        'un article refusé n\'arrête pas les suivants',
        build: () {
          when(
            () => repository.addItem(label: 'Valise cabine', unitPriceNet: 10),
          ).thenThrow(Exception('doublon'));
          when(
            () => repository.addItem(label: 'Sac à dos 50L', unitPriceNet: 15),
          ).thenAnswer((_) async => _item2);
          when(() => repository.getItems()).thenAnswer((_) async => [_item2]);
          return PriceGridBloc(repository, analytics);
        },
        seed: () => const PriceGridLoaded([]),
        act: (b) => b.add(const PriceGridSuggestionsAddRequested(suggestions)),
        expect: () => [
          isA<PriceGridLoaded>().having((s) => s.items, 'items', [_item2]),
        ],
      );

      blocTest<PriceGridBloc, PriceGridState>(
        'tous refusés : erreur puis grille relue',
        build: () {
          when(
            () => repository.addItem(
              label: any(named: 'label'),
              unitPriceNet: any(named: 'unitPriceNet'),
            ),
          ).thenThrow(Exception('hors ligne'));
          when(() => repository.getItems()).thenAnswer((_) async => []);
          return PriceGridBloc(repository, analytics);
        },
        seed: () => const PriceGridLoaded([]),
        act: (b) => b.add(const PriceGridSuggestionsAddRequested(suggestions)),
        expect: () => [isA<PriceGridError>(), const PriceGridLoaded([])],
      );

      blocTest<PriceGridBloc, PriceGridState>(
        'liste vide : rien ne se passe',
        build: () => PriceGridBloc(repository, analytics),
        act: (b) => b.add(const PriceGridSuggestionsAddRequested([])),
        expect: () => <PriceGridState>[],
      );
    });
  });
}
