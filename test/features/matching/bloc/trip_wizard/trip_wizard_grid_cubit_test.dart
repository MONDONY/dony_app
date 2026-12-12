import 'dart:async';

import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/grid_preview_item.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements PriceGridRepository {}

const _phone = PriceGridItemModel(
  id: 'p1',
  label: 'Téléphone',
  unitPriceNet: 30,
  unitPriceDisplay: 33,
  position: 0,
);

void main() {
  late _MockRepository repository;

  setUp(() => repository = _MockRepository());

  test('starts empty and unloaded', () {
    final c = TripWizardGridCubit(repository);

    expect(c.state.loaded, isFalse);
    expect(c.state.hasGrid, isFalse);
    unawaited(c.close());
  });

  test('load maps the profile grid', () async {
    when(() => repository.getItems()).thenAnswer((_) async => [_phone]);
    final c = TripWizardGridCubit(repository);

    await c.load();

    expect(c.state.loaded, isTrue);
    expect(c.state.hasGrid, isTrue);
    expect(c.state.items, const [
      GridPreviewItem(
        id: 'p1',
        label: 'Téléphone',
        unitPriceDisplay: 33,
        unitPriceNet: 30,
      ),
    ]);
    unawaited(c.close());
  });

  test('an empty grid is loaded but not a grid', () async {
    when(() => repository.getItems()).thenAnswer((_) async => const []);
    final c = TripWizardGridCubit(repository);

    await c.load();

    expect(c.state.loaded, isTrue);
    expect(c.state.hasGrid, isFalse);
    unawaited(c.close());
  });

  test('load reads once, refresh reads again', () async {
    when(() => repository.getItems()).thenAnswer((_) async => const []);
    final c = TripWizardGridCubit(repository);

    await c.load();
    await c.load();
    verify(() => repository.getItems()).called(1);

    when(() => repository.getItems()).thenAnswer((_) async => [_phone]);
    await c.refresh();
    expect(c.state.hasGrid, isTrue);
    unawaited(c.close());
  });

  test('a failed read stays silent and unloaded', () async {
    when(() => repository.getItems()).thenThrow(Exception('réseau'));
    final c = TripWizardGridCubit(repository);

    await c.load();

    expect(c.state.loaded, isFalse);
    expect(c.state.hasGrid, isFalse);
    unawaited(c.close());
  });

  test('a failed refresh keeps the grid already read', () async {
    when(() => repository.getItems()).thenAnswer((_) async => [_phone]);
    final c = TripWizardGridCubit(repository);
    await c.load();

    when(() => repository.getItems()).thenThrow(Exception('réseau'));
    await c.refresh();

    expect(c.state.hasGrid, isTrue);
    unawaited(c.close());
  });

  test('a refresh asked during a read runs right after it', () async {
    final first = Completer<List<PriceGridItemModel>>();
    var calls = 0;
    when(() => repository.getItems()).thenAnswer((_) {
      calls++;
      return calls == 1 ? first.future : Future.value([_phone]);
    });
    final c = TripWizardGridCubit(repository);

    final loading = c.load();
    final refreshing = c.refresh();
    first.complete(const []);
    await Future.wait([loading, refreshing]);

    verify(() => repository.getItems()).called(2);
    expect(c.state.hasGrid, isTrue);
    unawaited(c.close());
  });

  test('load waits for the read in flight', () async {
    final pending = Completer<List<PriceGridItemModel>>();
    when(() => repository.getItems()).thenAnswer((_) => pending.future);
    final c = TripWizardGridCubit(repository);
    unawaited(c.load());

    var done = false;
    unawaited(c.load().then((_) => done = true));
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse);

    pending.complete([_phone]);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(done, isTrue);
    verify(() => repository.getItems()).called(1);
    unawaited(c.close());
  });

  test('a read finishing after close emits nothing', () async {
    when(() => repository.getItems()).thenAnswer((_) async => [_phone]);
    final c = TripWizardGridCubit(repository);

    final reading = c.load();
    await c.close();
    await reading;

    expect(c.state.loaded, isFalse);
  });
}
