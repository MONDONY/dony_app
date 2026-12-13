import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/stray_arrival_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_stray_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _FakeBidEvent extends Fake implements BidEvent {}

final _cta = find.byKey(const Key('shopping-stray-cta'));

BidModel _cancelled({bool declarable = true, DateTime? arrival}) =>
    shoppingTestBid(
      status: 'CANCELLED',
      shopping: ShoppingView(
        state: ShoppingState.closed,
        merchantName: 'Zara',
        merchantCode: 'zara',
        expectedDeliveryDate: DateTime(2026, 12, 15),
        consentGiven: true,
        strayDeclarable: declarable,
        strayArrivalAt: arrival,
      ),
    );

void main() {
  late _MockRepository repository;
  late _MockBidBloc bidBloc;
  late _MockMedia media;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
    registerFallbackValue(_FakeBidEvent());
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() async {
    repository = _MockRepository();
    bidBloc = _MockBidBloc();
    media = _MockMedia();
    DonySnackbar.clearDedup();
    whenListen<BidState>(
      bidBloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );
    await getIt.reset();
    getIt.registerFactory<StrayArrivalCubit>(
      () => StrayArrivalCubit(repository, media),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> pump(WidgetTester tester, BidModel bid) async {
    tester.view.physicalSize = const Size(400, 900) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<BidBloc>.value(
            value: bidBloc,
            child: SingleChildScrollView(child: ShoppingStrayCard(bid: bid)),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('visibilité', () {
    test('seulement quand le back dit que le carton est déclarable', () {
      expect(ShoppingStrayCard.shows(_cancelled()), isTrue);
      expect(ShoppingStrayCard.shows(_cancelled(declarable: false)), isFalse);
      // Colis ordinaire, achat en ligne sans bloc : jamais.
      expect(
        ShoppingStrayCard.shows(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
        isFalse,
      );
      expect(
        ShoppingStrayCard.shows(shoppingTestBid(withShopping: false)),
        isFalse,
      );
      // Déclaré, donc plus déclarable.
      expect(
        ShoppingStrayCard.shows(
          _cancelled(declarable: false, arrival: DateTime(2026, 12, 20)),
        ),
        isFalse,
      );
    });

    testWidgets('« J\'ai reçu le carton » affiché si déclarable', (
      tester,
    ) async {
      await pump(tester, _cancelled());
      expect(_cta, findsOneWidget);
      expect(find.text('J\'ai reçu le carton'), findsWidgets);
    });

    testWidgets('rien quand le carton n\'est pas déclarable', (tester) async {
      await pump(tester, _cancelled(declarable: false));
      expect(_cta, findsNothing);
      expect(find.byType(DonyButton), findsNothing);
    });
  });

  group('flux', () {
    testWidgets(
      'carton déclaré : la fiche du back remplace celle de l\'écran',
      (tester) async {
        final answer = _cancelled(
          declarable: false,
          arrival: DateTime(2026, 12, 20),
        );
        when(
          () => repository.declareStray(any(), any(), any()),
        ).thenAnswer((_) async => answer);
        await pump(tester, _cancelled());

        await tester.tap(_cta);
        await settle(tester);
        await tester.tap(find.byKey(const Key('shopping-stray-submit')));
        await settle(tester);

        final events = verify(() => bidBloc.add(captureAny())).captured;
        expect(events.whereType<BidDetailReplaced>().single.bid, answer);
        expect(find.textContaining('Nous prévenons Awa'), findsOneWidget);
      },
    );

    testWidgets('photo en échec puis « Déclarer » : la fiche du back remplace '
        'celle de l\'écran (BidDetailReplaced)', (tester) async {
      final answer = _cancelled(
        declarable: false,
        arrival: DateTime(2026, 12, 20),
      );
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenAnswer((_) async => answer);
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/carton-introuvable.jpg'));
      await pump(tester, _cancelled());

      await tester.tap(_cta);
      await settle(tester);
      final add = find.byKey(const Key('shopping-reception-add-photo'));
      await tester.tap(add);
      await settle(tester);
      await tester.tap(find.text('Prendre une photo'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-stray-submit')));
      await settle(tester);

      final events = verify(() => bidBloc.add(captureAny())).captured;
      expect(events.whereType<BidDetailReplaced>().single.bid, answer);
      expect(find.text('Déclarer'), findsNothing);
      expect(find.textContaining('Nous prévenons Awa'), findsOneWidget);
    });

    testWidgets('409 shopping-stray-not-allowed : message du catalogue, puis '
        'fiche relue', (tester) async {
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException('non', code: 'shopping-stray-not-allowed'),
      );
      await pump(tester, _cancelled());

      await tester.tap(_cta);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-stray-submit')));
      await settle(tester);

      expect(
        find.text(
          "Vous ne pouvez déclarer l'arrivée d'un carton que sur un colis "
          'annulé ou refusé.',
        ),
        findsOneWidget,
      );
      expect(find.text('Déclarer'), findsNothing);
      final events = verify(() => bidBloc.add(captureAny())).captured;
      expect(events.whereType<BidDetailRequested>().single.bidId, 'bid-shop-1');
      expect(events.whereType<BidDetailReplaced>(), isEmpty);
    });

    testWidgets('409 déjà déclaré : la fiche est relue, sans message', (
      tester,
    ) async {
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );
      await pump(tester, _cancelled());

      await tester.tap(_cta);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-stray-submit')));
      await settle(tester);

      final events = verify(() => bidBloc.add(captureAny())).captured;
      expect(events.whereType<BidDetailRequested>().single.bidId, 'bid-shop-1');
      expect(find.textContaining('Nous prévenons'), findsNothing);
      expect(find.text('Déclarer'), findsNothing);
    });
  });
}
