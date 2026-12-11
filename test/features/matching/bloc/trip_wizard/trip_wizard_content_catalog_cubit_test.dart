import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements IContentCategoryRepository {}

void main() {
  late _MockRepository repository;

  setUp(() => repository = _MockRepository());

  final fallbackLabels = fallbackCatalog.map((c) => c.label).toList();

  test('starts on the embedded catalog, without waiting for the network', () {
    final cubit = TripWizardContentCatalogCubit(repository);
    addTearDown(cubit.close);

    expect(cubit.state, fallbackLabels);
    verifyNever(() => repository.getCategories());
  });

  test('load replaces the labels with the server catalog, once', () async {
    when(() => repository.getCategories()).thenAnswer(
      (_) async => const [
        ContentCategory(code: 'A', label: 'Alpha', emoji: 'a'),
        ContentCategory(code: 'B', label: 'Beta', emoji: 'b'),
      ],
    );
    final cubit = TripWizardContentCatalogCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.load();

    expect(cubit.state, ['Alpha', 'Beta']);
    verify(() => repository.getCategories()).called(1);
  });

  test('an empty server catalog keeps the embedded one', () async {
    when(() => repository.getCategories()).thenAnswer((_) async => const []);
    final cubit = TripWizardContentCatalogCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, fallbackLabels);
  });

  test(
    'a failing read keeps the embedded catalog and does not throw',
    () async {
      when(() => repository.getCategories()).thenThrow(Exception('boom'));
      final cubit = TripWizardContentCatalogCubit(repository);
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state, fallbackLabels);
    },
  );

  test('a read that ends after close emits nothing', () async {
    when(() => repository.getCategories()).thenAnswer((_) async {
      return const [ContentCategory(code: 'A', label: 'Alpha', emoji: 'a')];
    });
    final cubit = TripWizardContentCatalogCubit(repository);

    final loading = cubit.load();
    await cubit.close();
    await loading;

    expect(cubit.state, fallbackLabels);
  });
}
