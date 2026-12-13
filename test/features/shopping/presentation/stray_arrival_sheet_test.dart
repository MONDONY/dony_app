import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/stray_arrival_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/stray_arrival_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

final _submit = find.byKey(const Key('shopping-stray-submit'));
final _addPhoto = find.byKey(const Key('shopping-reception-add-photo'));
final _comment = find.byKey(const Key('shopping-stray-comment'));

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late List<StrayArrivalOutcome?> outcomes;
  var picked = 0;
  final answer = shoppingTestBid();

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() async {
    repository = _MockRepository();
    media = _MockMedia();
    outcomes = [];
    picked = 0;
    DonySnackbar.clearDedup();
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/carton-introuvable-${picked++}.jpg'));
    when(() => repository.uploadReceptionPhoto(any(), any())).thenAnswer(
      (inv) async => 'tracking/${inv.positionalArguments[0]}/p$picked.jpg',
    );
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenAnswer((_) async => answer);
    await getIt.reset();
    getIt.registerFactory<StrayArrivalCubit>(
      () => StrayArrivalCubit(repository, media),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    BidModel? bid,
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async => outcomes.add(
                  await StrayArrivalSheet.show(
                    context,
                    bid ?? shoppingTestBid(status: 'CANCELLED'),
                  ),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await settle(tester);
  }

  Future<void> addPhoto(
    WidgetTester tester, {
    String takePhoto = 'Prendre une photo',
  }) async {
    await tester.ensureVisible(_addPhoto);
    await tester.tap(_addPhoto);
    await settle(tester);
    await tester.tap(find.text(takePhoto));
    await settle(tester);
  }

  testWidgets('contenu : titre, rappel d adresse masquée, bouton Déclarer', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('J\'ai reçu le carton'), findsOneWidget);
    expect(
      find.textContaining('Déclarez-le pour prévenir Awa'),
      findsOneWidget,
    );
    expect(find.text('Votre adresse reste masquée pour Awa.'), findsOneWidget);
    expect(find.textContaining('Photos', findRichText: true), findsOneWidget);
    expect(find.text('Déclarer'), findsOneWidget);
    // Le bouton est dans le pied collant, pas dans le contenu qui défile.
    expect(
      find.ancestor(of: _submit, matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );
    expect(tester.widget<DonyButton>(_submit).onPressed, isNotNull);
  });

  testWidgets('sans prénom d expéditeur : « l\'expéditeur »', (tester) async {
    await open(tester, bid: shoppingTestBid(senderName: null));
    expect(
      find.textContaining('Déclarez-le pour prévenir l\'expéditeur'),
      findsOneWidget,
    );
  });

  testWidgets('sans photo ni commentaire : déclaration valide, fiche rendue', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(_submit);
    await settle(tester);

    verify(
      () => repository.declareStray('bid-shop-1', <String>[], null),
    ).called(1);
    expect(outcomes, hasLength(1));
    expect(outcomes.single, isA<StrayArrivalDone>());
    expect((outcomes.single! as StrayArrivalDone).bid, answer);
    expect(find.text('Déclarer'), findsNothing);
  });

  testWidgets('photos et commentaire partent avec la déclaration', (
    tester,
  ) async {
    await open(tester);
    await addPhoto(tester);
    await addPhoto(tester);
    await tester.enterText(_comment, '  Le carton est fermé.  ');
    await tester.pump();

    await tester.tap(_submit);
    await settle(tester);

    verify(
      () => repository.declareStray(
        'bid-shop-1',
        any(that: hasLength(2)),
        'Le carton est fermé.',
      ),
    ).called(1);
    expect(outcomes.single, isA<StrayArrivalDone>());
  });

  testWidgets('jamais plus de 4 photos : la case Ajouter disparaît', (
    tester,
  ) async {
    await open(tester);
    for (var i = 0; i < 4; i++) {
      await addPhoto(tester);
    }
    expect(_addPhoto, findsNothing);
    verify(() => media.pick(source: any(named: 'source'))).called(4);
  });

  testWidgets(
    '409 déjà déclaré : feuille fermée, fiche à relire, aucun message',
    (tester) async {
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );
      await open(tester);
      await tester.tap(_submit);
      await settle(tester);

      expect(outcomes.single, isA<StrayArrivalStale>());
      expect(find.text('Déclarer'), findsNothing);
      // Aucun message bloquant : ni feuille d'erreur, ni snack.
      expect(find.byType(DonySnackbar), findsNothing);
      expect(find.textContaining('déjà'), findsNothing);
    },
  );

  testWidgets('autre échec : la feuille reste ouverte, nouvel essai possible', (
    tester,
  ) async {
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenThrow(const NetworkException('offline'));
    await open(tester);
    await tester.tap(_submit);
    await settle(tester);

    expect(outcomes, isEmpty);
    expect(find.text('Déclarer'), findsOneWidget);
    expect(tester.widget<DonyButton>(_submit).onPressed, isNotNull);

    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenAnswer((_) async => answer);
    await tester.tap(_submit);
    await settle(tester);
    expect(outcomes.single, isA<StrayArrivalDone>());
  });

  group('après une photo en échec', () {
    const photoFailed = 'La photo n\'a pas pu être envoyée. Réessayez.';

    /// Une photo dont l'envoi échoue, puis le temps que son message passe.
    Future<void> failOnePhoto(WidgetTester tester) async {
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await addPhoto(tester);
      expect(find.text(photoFailed), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      expect(find.text(photoFailed), findsNothing);
    }

    testWidgets('« Déclarer » quand même : la déclaration part, la feuille '
        'se ferme sur la fiche rendue', (tester) async {
      await open(tester);
      await failOnePhoto(tester);

      await tester.tap(_submit);
      await settle(tester);

      verify(
        () => repository.declareStray('bid-shop-1', <String>[], null),
      ).called(1);
      expect(outcomes.single, isA<StrayArrivalDone>());
      expect((outcomes.single! as StrayArrivalDone).bid, answer);
      expect(find.text('Déclarer'), findsNothing);
    });

    testWidgets('409 déjà déclaré : feuille fermée, fiche relue, pas le '
        'message de la photo', (tester) async {
      await open(tester);
      await failOnePhoto(tester);
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );

      await tester.tap(_submit);
      await settle(tester);

      expect(outcomes.single, isA<StrayArrivalStale>());
      expect(find.text(photoFailed), findsNothing);
      expect(find.text('Déclarer'), findsNothing);
    });

    testWidgets('échec réseau : la vraie erreur est affichée, jamais celle '
        'de la photo, la feuille reste ouverte', (tester) async {
      await open(tester);
      await failOnePhoto(tester);
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenThrow(const NetworkException('offline'));

      await tester.tap(_submit);
      await settle(tester);

      final expected = ErrorPresenter.resolve(
        const NetworkException('offline'),
        l10n: lookupAppLocalizations(AppL10n.fr),
      );
      expect(find.text(expected.message), findsOneWidget);
      expect(find.text(photoFailed), findsNothing);
      expect(outcomes, isEmpty);
      expect(find.text('Déclarer'), findsOneWidget);
      expect(tester.widget<DonyButton>(_submit).onPressed, isNotNull);
    });
  });

  for (final (name, locale, takePhoto) in [
    ('FR', AppL10n.fr, 'Prendre une photo'),
    ('EN', const Locale('en'), 'Take a photo'),
  ]) {
    testWidgets('360 dp $name : aucun débordement, bouton sur une ligne', (
      tester,
    ) async {
      enableEnglishForTest();
      await open(tester, locale: locale, size: const Size(360, 780));
      await addPhoto(tester, takePhoto: takePhoto);
      expect(tester.takeException(), isNull);
      final box = tester.getSize(_submit);
      expect(box.height, lessThanOrEqualTo(56));
      expect(box.width, greaterThan(250));
    });
  }
}

void enableEnglishForTest() {
  AppL10n.debugEnglishEnabled = true;
  addTearDown(() => AppL10n.debugEnglishEnabled = null);
}
