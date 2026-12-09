import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/commission_grid_store.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_wizard_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_progress_bar.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_wizard_scaffold.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/commission_grid_test_doubles.dart';
import '../../../../helpers/error_reporting_test_doubles.dart';

/// Parcours « Faire une demande » en quatre écrans, branché dans le vrai
/// `CreateBidScreen` : avancer, champs manquants, retour sans perte, tuiles
/// du récapitulatif, et les mêmes événements BLoC qu'avant le parcours.

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

class _MockBidPhotosCubit extends MockCubit<List<BidPhotoUpload>>
    implements BidPhotosCubit {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _MockNegotiationBloc
    extends MockBloc<BidNegotiationEvent, BidNegotiationState>
    implements BidNegotiationBloc {}

class _FakeBidEvent extends Fake implements BidEvent {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

const _readyPhoto = BidPhotoUpload(
  localId: 'p0',
  localPath: '/tmp/none.jpg',
  status: BidPhotoUploadStatus.ready,
  remoteKey: 'bids/photo-1.jpg',
);

AnnouncementModel _announcement({
  Set<BidPaymentMethod> methods = const {BidPaymentMethod.stripe},
  bool negotiable = false,
  DateTime? handoverDeadline,
  List<AnnouncementGridItemModel> grid = const [],
}) => AnnouncementModel(
  id: 'ann-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 20),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 8,
  status: 'ACTIVE',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedContentTypes: const ['Vêtements', 'Chaussures'],
  refusedTypes: const ['Alcool'],
  acceptedPaymentMethods: methods,
  negotiable: negotiable,
  handoverDeadline: handoverDeadline,
  priceGridItems: grid,
);

Widget _harness(
  AnnouncementModel announcement, {
  bool negotiation = false,
  Map<String, int> initialGridQuantities = const {},
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, state) => Scaffold(
          body: Builder(
            builder: (inner) => TextButton(
              onPressed: () => inner.push('/create'),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/create',
        builder: (_, state) => CreateBidScreen(
          announcement: announcement,
          negotiation: negotiation,
          initialGridQuantities: initialGridQuantities,
        ),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    theme: AppTheme.light(),
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
  );
}

void main() {
  late _MockBidBloc bidBloc;
  late _MockNegotiationBloc negotiationBloc;
  late _MockBidPhotosCubit photosCubit;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(_FakeBidEvent());
    registerFallbackValue(_FakeRecipientEvent());
    registerFallbackValue(const BidNegotiationFetchRequested('fallback'));
  });

  setUp(() {
    registerNoopErrorReporting();
    DonySnackbar.clearDedup();

    bidBloc = _MockBidBloc();
    when(() => bidBloc.state).thenReturn(BidInitial());
    when(() => bidBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => bidBloc.close()).thenAnswer((_) async {});

    final paymentBloc = _MockPaymentBloc();
    when(() => paymentBloc.state).thenReturn(const PaymentInitial());
    when(() => paymentBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => paymentBloc.close()).thenAnswer((_) async {});

    final walletBloc = _MockWalletBloc();
    when(() => walletBloc.state).thenReturn(WalletInitial());
    when(() => walletBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => walletBloc.close()).thenAnswer((_) async {});

    photosCubit = _MockBidPhotosCubit();
    when(() => photosCubit.state).thenReturn(const [_readyPhoto]);
    when(() => photosCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => photosCubit.close()).thenAnswer((_) async {});
    when(() => photosCubit.readyKeys).thenReturn(const ['bids/photo-1.jpg']);
    when(() => photosCubit.canAddMore).thenReturn(true);

    final recipientBloc = _MockRecipientBloc();
    when(() => recipientBloc.state).thenReturn(const RecipientState());
    when(() => recipientBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => recipientBloc.close()).thenAnswer((_) async {});

    negotiationBloc = _MockNegotiationBloc();
    when(() => negotiationBloc.state).thenReturn(const BidNegotiationInitial());
    when(() => negotiationBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => negotiationBloc.close()).thenAnswer((_) async {});

    void register<T extends Object>(T Function() factory) {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
      getIt.registerFactory<T>(factory);
    }

    register<BidBloc>(() => bidBloc);
    register<PaymentBloc>(() => paymentBloc);
    register<WalletBloc>(() => walletBloc);
    register<BidPhotosCubit>(() => photosCubit);
    register<RecipientBloc>(() => recipientBloc);
    register<BidNegotiationBloc>(() => negotiationBloc);
    register<IContentCategoryRepository>(_FakeContentCategoryRepository.new);
  });

  tearDown(() {
    void unregister<T extends Object>() {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
    }

    unregister<BidBloc>();
    unregister<PaymentBloc>();
    unregister<WalletBloc>();
    unregister<BidPhotosCubit>();
    unregister<RecipientBloc>();
    unregister<BidNegotiationBloc>();
    unregister<IContentCategoryRepository>();
  });

  Future<void> open(
    WidgetTester tester, {
    AnnouncementModel? announcement,
    bool negotiation = false,
    Map<String, int> initialGridQuantities = const {},
    Size size = const Size(800, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _harness(
        announcement ?? _announcement(),
        negotiation: negotiation,
        initialGridQuantities: initialGridQuantities,
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Le bouton de paiement passe en chargement (animation sans fin) : pas de
  /// pumpAndSettle après le tap.
  Future<void> pay(WidgetTester tester) async {
    final button = find.byKey(const Key('summary-pay-button'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
  }

  Future<void> next(WidgetTester tester) =>
      tapVisible(tester, find.text('Suivant'));

  Future<void> toParcel(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(const Key('weight-chip-5')));
    await next(tester);
  }

  Future<void> toRecipient(WidgetTester tester) async {
    await toParcel(tester);
    await tapVisible(
      tester,
      find.byKey(const Key('parcel-content-chip-Vêtements')),
    );
    await next(tester);
  }

  Future<void> fillRecipient(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('recipient-step-name-field')),
      'Awa Diop',
    );
    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      '+221771234567',
    );
    await tester.enterText(
      find.byKey(const Key('recipient-step-value-field')),
      '120',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byType(Checkbox).last);
  }

  Future<void> toSummary(WidgetTester tester) async {
    await toRecipient(tester);
    await fillRecipient(tester);
    await next(tester);
    expect(find.text('Tout est bon ?'), findsOneWidget);
  }

  testWidgets('Suivant sur l\'écran 1 à 0 kg : reste, message en orange, '
      '« Complétez ce qui est en orange »', (tester) async {
    await open(tester);
    expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsOneWidget);

    await next(tester);

    expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsOneWidget);
    expect(
      find.text('Choisissez le poids avec + ou un raccourci'),
      findsOneWidget,
    );
    expect(find.text('Complétez ce qui est en orange'), findsOneWidget);
  });

  testWidgets('articles choisis sur le profil du GP Pro : déjà remplis, '
      'Suivant passe sans choisir de kilos', (tester) async {
    await open(
      tester,
      announcement: _announcement(
        grid: const [
          AnnouncementGridItemModel(
            id: 'g1',
            label: 'Téléphone',
            unitPriceDisplay: 42,
          ),
        ],
      ),
      initialGridQuantities: const {'g1': 2},
    );
    await next(tester);
    expect(find.text('Montrez-nous votre colis'), findsOneWidget);
  });

  testWidgets('5 kg, Suivant : « Montrez-nous votre colis », barre à 50 %', (
    tester,
  ) async {
    await open(tester);
    await toParcel(tester);

    expect(find.text('Montrez-nous votre colis'), findsOneWidget);
    expect(
      tester
          .widget<FractionallySizedBox>(
            find.descendant(
              of: find.byType(CreateBidProgressBar),
              matching: find.byType(FractionallySizedBox),
            ),
          )
          .widthFactor,
      0.5,
    );
  });

  testWidgets('photo prête + Vêtements : écran 3 ; nom vide, Suivant : '
      'message du nom', (tester) async {
    await open(tester);
    await toRecipient(tester);

    expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
    await next(tester);
    expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
    expect(find.text('Indiquez le prénom et le nom'), findsOneWidget);
    expect(find.text('Complétez ce qui est en orange'), findsOneWidget);
  });

  testWidgets('R11 : « Autre » = contenu refusé par le voyageur, l\'écran 2 '
      'refuse Suivant avec un message en orange', (tester) async {
    await open(tester);
    await toParcel(tester);

    await tapVisible(
      tester,
      find.byKey(const Key('parcel-content-chip-other')),
    );
    await tester.enterText(
      find.byKey(const Key('parcel-other-field')),
      'alcool',
    );
    await tester.pumpAndSettle();
    await next(tester);

    expect(find.text('Montrez-nous votre colis'), findsOneWidget);
    expect(find.textContaining('Ce voyageur n\'accepte pas'), findsOneWidget);

    // Le texte corrigé débloque l'écran.
    await tester.enterText(
      find.byKey(const Key('parcel-other-field')),
      'Jouets',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Ce voyageur n\'accepte pas'), findsNothing);
    await next(tester);
    expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
  });

  testWidgets('retour Android sur l\'écran 3 : écran 2, puis Suivant : le nom '
      'et le téléphone saisis sont toujours là', (tester) async {
    await open(tester);
    await toRecipient(tester);
    await tester.enterText(
      find.byKey(const Key('recipient-step-name-field')),
      'Awa Diop',
    );
    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      '+221771234567',
    );
    await tester.pumpAndSettle();

    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Montrez-nous votre colis'), findsOneWidget);

    await next(tester);
    expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
    expect(find.text('Awa Diop'), findsOneWidget);
    expect(find.text('+221771234567'), findsOneWidget);
  });

  testWidgets('écran 4, tuile Poids : écran 1 avec la valeur gardée', (
    tester,
  ) async {
    await open(tester);
    await toSummary(tester);

    await tapVisible(tester, find.byKey(const Key('summary-tile-0')));
    expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('weight-field')),
    );
    expect(field.controller!.text, '5');
  });

  group('défilement remis en haut à chaque écran', () {
    ScrollController body(WidgetTester tester) => tester
        .widget<SingleChildScrollView>(
          find
              .descendant(
                of: find.byType(CreateBidWizardScaffold),
                matching: find.byType(SingleChildScrollView),
              )
              .first,
        )
        .controller!;

    testWidgets('écran 2 défilé, Suivant : l\'écran 3 s\'ouvre en haut', (
      tester,
    ) async {
      await open(tester, size: const Size(360, 640));
      await toParcel(tester);
      await tapVisible(
        tester,
        find.byKey(const Key('parcel-content-chip-Vêtements')),
      );
      body(tester).jumpTo(body(tester).position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(body(tester).offset, greaterThan(0));

      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();

      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
      expect(body(tester).offset, 0);
    });

    testWidgets('récapitulatif défilé, tuile Destinataire : l\'écran 3 '
        's\'ouvre en haut', (tester) async {
      await open(tester, size: const Size(360, 640));
      await toSummary(tester);
      final tile = find.byKey(const Key('summary-tile-2'));
      // Sous le titre : la tuile reste à l'écran.
      body(tester).jumpTo(30);
      await tester.pumpAndSettle();
      expect(body(tester).offset, greaterThan(0));

      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
      expect(body(tester).offset, 0);
    });

    testWidgets('« Suivant » refusé : le défilement vers le champ manquant '
        'n\'est pas annulé', (tester) async {
      await open(tester, size: const Size(360, 640));
      await toRecipient(tester);
      // Nom et téléphone remplis : seuls la valeur et la douane manquent,
      // plus bas dans l'écran.
      await tester.enterText(
        find.byKey(const Key('recipient-step-name-field')),
        'Awa Diop',
      );
      await tester.enterText(
        find.byKey(const Key('recipient-step-phone-field')),
        '+221771234567',
      );
      body(tester).jumpTo(0);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();

      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
      expect(body(tester).offset, greaterThan(0));
    });
  });

  testWidgets('écran 4, carte, Payer : BidCheckoutRequested avec les mêmes '
      'champs qu\'avant le parcours', (tester) async {
    await open(tester);
    await toSummary(tester);

    await pay(tester);

    final events = verify(() => bidBloc.add(captureAny())).captured;
    final checkout = events.whereType<BidCheckoutRequested>().single;
    expect(checkout.announcementId, 'ann-1');
    expect(checkout.weightKg, 5);
    expect(checkout.description, 'Vêtements');
    expect(checkout.contentCategory, 'Vêtements');
    expect(checkout.recipientName, 'Awa Diop');
    expect(checkout.recipientPhone, '+221771234567');
    expect(checkout.recipientUsername, isNull);
    expect(checkout.parcelValue, 120);
    expect(checkout.customsRiskAcknowledged, isFalse);
    expect(checkout.photoKeys, ['bids/photo-1.jpg']);
  });

  testWidgets('écran 4, espèces, Envoyer ma demande : BidCreateRequested en '
      'espèces', (tester) async {
    await open(
      tester,
      announcement: _announcement(
        methods: const {BidPaymentMethod.stripe, BidPaymentMethod.cash},
      ),
    );
    await toSummary(tester);

    await tapVisible(tester, find.byKey(const Key('summary-pay-cash')));
    expect(find.text('Envoyer ma demande'), findsOneWidget);
    await pay(tester);

    final events = verify(() => bidBloc.add(captureAny())).captured;
    final create = events.whereType<BidCreateRequested>().single;
    expect(create.paymentMethod, BidPaymentMethod.cash);
    expect(create.weightKg, 5);
    expect(create.description, 'Vêtements');
    expect(create.parcelValue, 120);
    expect(create.photoKeys, ['bids/photo-1.jpg']);
  });

  testWidgets('négociation : prix prérempli, Envoyer ma proposition : '
      'BidNegotiationProposeRequested', (tester) async {
    await open(
      tester,
      announcement: _announcement(negotiable: true),
      negotiation: true,
    );
    await toSummary(tester);

    expect(find.text('Envoyer ma proposition'), findsOneWidget);
    await pay(tester);

    final events = verify(() => negotiationBloc.add(captureAny())).captured;
    final propose = events.whereType<BidNegotiationProposeRequested>().single;
    expect(propose.weightKg, 5);
    expect(propose.description, 'Vêtements');
    expect(propose.recipientName, 'Awa Diop');
    expect(propose.parcelValue, 120);
    expect(propose.proposedTotalEur, greaterThan(0));
    expect(propose.paymentMethod, BidPaymentMethod.stripe);
  });

  testWidgets('écran 1 : 5 kg, carte prix avec total et prix au kilo frais '
      'inclus', (tester) async {
    await open(tester);
    await tapVisible(tester, find.byKey(const Key('weight-chip-5')));

    expect(find.byKey(const Key('weight-price-total')), findsOneWidget);
    expect(
      find.textContaining('/ kg, frais de service inclus'),
      findsOneWidget,
    );
  });

  testWidgets('Précédent sur l\'écran 2 : écran 1, poids gardé', (
    tester,
  ) async {
    await open(tester);
    await toParcel(tester);

    await tapVisible(tester, find.text('Précédent'));
    expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('weight-field')),
    );
    expect(field.controller!.text, '5');
  });

  testWidgets('R11 : mot entier d\'un contenu refusé dans « Autre » bloque '
      'aussi', (tester) async {
    await open(tester);
    await toParcel(tester);
    await tapVisible(
      tester,
      find.byKey(const Key('parcel-content-chip-Vêtements')),
    );
    await tapVisible(
      tester,
      find.byKey(const Key('parcel-content-chip-other')),
    );
    await tester.enterText(
      find.byKey(const Key('parcel-other-field')),
      'Une bouteille d\'Alcool',
    );
    await tester.pumpAndSettle();
    await next(tester);

    expect(find.text('Montrez-nous votre colis'), findsOneWidget);
    expect(find.textContaining('Ce voyageur n\'accepte pas'), findsOneWidget);
  });

  testWidgets('écran 4 : tuiles poids, colis, destinataire, valeur signée', (
    tester,
  ) async {
    await open(tester);
    await toSummary(tester);

    expect(find.text('5 kg'), findsOneWidget);
    expect(find.text('Vêtements, avec 1 photo'), findsOneWidget);
    expect(find.text('Awa Diop'), findsOneWidget);
    expect(find.textContaining('douane signée'), findsOneWidget);
    // Même total sur la ligne du récapitulatif et sur le bouton.
    final total = tester
        .widget<Text>(find.byKey(const Key('summary-total-amount')))
        .data!;
    expect(find.text('Payer $total'), findsOneWidget);
  });

  testWidgets('écran 4, + Code promo : la feuille demande un devis avec le '
      'code', (tester) async {
    await open(tester);
    await toSummary(tester);

    await tapVisible(tester, find.byKey(const Key('summary-promo-link')));
    await tester.enterText(find.byKey(const Key('promo-code-field')), 'YA10');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promo-code-apply')));
    await tester.pumpAndSettle();

    final events = verify(() => bidBloc.add(captureAny())).captured;
    final quote = events
        .whereType<BidQuoteRequested>()
        .where((e) => e.promoCode != null)
        .single;
    expect(quote.promoCode, 'YA10');
    expect(quote.weightKg, 5);
  });

  Future<void> addCustomItem(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(const Key('custom-item-add')));
    await tester.enterText(
      find.byKey(const Key('custom-item-label')),
      'Sac de riz',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byKey(const Key('custom-item-amount')), '9');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('custom-item-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('négociation : un article hors grille, rien de coché, Suivant '
      'à l\'écran 2 : écran 3 (le contenu est déjà dit)', (tester) async {
    await open(
      tester,
      announcement: _announcement(negotiable: true),
      negotiation: true,
    );
    await addCustomItem(tester);
    await next(tester);
    expect(find.text('Montrez-nous votre colis'), findsOneWidget);

    await next(tester);
    expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
    expect(find.text('Touchez au moins un contenu'), findsNothing);
  });

  group('récapitulatif d\'une proposition de prix', () {
    testWidgets('« Votre proposition » montre le prix proposé, pas de code '
        'promo ; la ligne ramène à l\'écran 1', (tester) async {
      await open(
        tester,
        announcement: _announcement(negotiable: true),
        negotiation: true,
      );
      await tapVisible(tester, find.byKey(const Key('weight-chip-5')));
      await tester.enterText(
        find.byKey(const Key('negotiation-proposal-field')),
        '33',
      );
      await tester.pumpAndSettle();
      await next(tester);
      await tapVisible(
        tester,
        find.byKey(const Key('parcel-content-chip-Vêtements')),
      );
      await next(tester);
      await fillRecipient(tester);
      await next(tester);
      expect(find.text('Tout est bon ?'), findsOneWidget);

      expect(find.text('Votre proposition'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('summary-proposal-amount')))
            .data,
        contains('33'),
      );
      expect(find.byKey(const Key('summary-promo-link')), findsNothing);

      await tapVisible(tester, find.byKey(const Key('summary-proposal-row')));
      expect(
        find.byKey(const Key('negotiation-proposal-field')),
        findsOneWidget,
      );
    });

    testWidgets('articles hors grille seuls : tuile Poids « 1 article »', (
      tester,
    ) async {
      await open(
        tester,
        announcement: _announcement(negotiable: true),
        negotiation: true,
      );
      await addCustomItem(tester);
      await next(tester);
      await next(tester);
      await fillRecipient(tester);
      await next(tester);
      expect(find.text('Tout est bon ?'), findsOneWidget);

      expect(find.text('1 article'), findsOneWidget);
      expect(find.text('0 article sélectionné'), findsNothing);
      expect(find.text('0 articles sélectionnés'), findsNothing);
    });
  });

  testWidgets('trajet mixte : 5 kg et un article, tuile Poids « 5 kg + 1 '
      'article »', (tester) async {
    await open(
      tester,
      announcement: _announcement(
        grid: const [
          AnnouncementGridItemModel(
            id: 'valise',
            label: 'Valise',
            unitPriceNet: 10,
            unitPriceDisplay: 10,
          ),
        ],
      ),
    );
    await tapVisible(tester, find.byKey(const Key('weight-chip-5')));
    await tapVisible(tester, find.byKey(const Key('grid-item-add-valise')));
    await next(tester);
    await tapVisible(
      tester,
      find.byKey(const Key('parcel-content-chip-Vêtements')),
    );
    await next(tester);
    await fillRecipient(tester);
    await next(tester);
    expect(find.text('Tout est bon ?'), findsOneWidget);

    expect(find.text('5 kg + 1 article'), findsOneWidget);
  });

  testWidgets('envoi en cours : tuiles et « Précédent » ne changent plus '
      'd\'écran', (tester) async {
    await open(tester);
    await toSummary(tester);
    await pay(tester);
    verify(() => bidBloc.add(any(that: isA<BidCheckoutRequested>()))).called(1);

    await tester.tap(find.byKey(const Key('summary-tile-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('summary-previous-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tout est bon ?'), findsOneWidget);
    expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsNothing);
  });

  testWidgets('prix proposé modifié seul : la croix demande confirmation', (
    tester,
  ) async {
    await open(
      tester,
      announcement: _announcement(negotiable: true),
      negotiation: true,
    );
    await tester.enterText(
      find.byKey(const Key('negotiation-proposal-field')),
      '12',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
  });

  testWidgets('croix sur l\'écran 2 avec un brouillon modifié : la '
      'confirmation de sortie s\'affiche', (tester) async {
    await open(tester);
    await toParcel(tester);

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
    expect(find.text('Montrez-nous votre colis'), findsOneWidget);
  });

  group('analytics du parcours', () {
    late _MockAnalytics analytics;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      if (getIt.isRegistered<CreateBidWizardCubit>()) {
        getIt.unregister<CreateBidWizardCubit>();
      }
      getIt.registerFactory<CreateBidWizardCubit>(
        () => CreateBidWizardCubit(analytics),
      );
    });

    tearDown(() {
      if (getIt.isRegistered<CreateBidWizardCubit>()) {
        getIt.unregister<CreateBidWizardCubit>();
      }
    });

    testWidgets('ouverture : bid_create_step_viewed {step: 1} émis une seule '
        'fois', (tester) async {
      await open(tester);
      // Quelques images de plus : rien n'est réémis.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.bidCreateStepViewed,
          properties: {'step': 1},
        ),
      ).called(1);

      // L'écran 2 est mesuré par le cubit, l'écran 1 n'est pas remesuré.
      await toParcel(tester);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.bidCreateStepViewed,
          properties: {'step': 2},
        ),
      ).called(1);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.bidCreateStepViewed,
          properties: {'step': 1},
        ),
      );
    });
  });

  group('devis de fond (grille de commission)', () {
    setUp(CommissionGridStore.reset);

    /// Écrans 1 à 3 parcourus sans laisser passer l'attente du devis
    /// automatique (400 ms) : aucune image n'avance l'horloge.
    Future<void> rushToSummary(WidgetTester tester) async {
      Future<void> tapNow(Finder finder) async {
        await tester.tap(finder);
        await tester.pump();
      }

      await tester.enterText(find.byKey(const Key('weight-field')), '5');
      await tester.pump();
      await tapNow(find.text('Suivant'));
      await tapNow(find.byKey(const Key('parcel-content-chip-Vêtements')));
      await tapNow(find.text('Suivant'));
      await tester.enterText(
        find.byKey(const Key('recipient-step-name-field')),
        'Awa Diop',
      );
      await tester.enterText(
        find.byKey(const Key('recipient-step-phone-field')),
        '+221771234567',
      );
      await tester.enterText(
        find.byKey(const Key('recipient-step-value-field')),
        '120',
      );
      await tester.pump();
      await tapNow(find.byType(Checkbox).last);
      await tapNow(find.text('Suivant'));
    }

    List<BidQuoteRequested> quotes() => verify(
      () => bidBloc.add(captureAny(that: isA<BidQuoteRequested>())),
    ).captured.cast<BidQuoteRequested>();

    testWidgets('sans quitter l\'écran, le devis part après l\'attente', (
      tester,
    ) async {
      useTestCommissionGrid();
      await open(tester);
      await tester.enterText(find.byKey(const Key('weight-field')), '5');
      await tester.pump();
      verifyNever(() => bidBloc.add(any(that: isA<BidQuoteRequested>())));

      await tester.pump(const Duration(milliseconds: 500));
      expect(quotes(), hasLength(1));
    });

    testWidgets('passage rapide jusqu\'au récapitulatif : le devis de fond '
        'part quand même, le total affiché est celui du serveur', (
      tester,
    ) async {
      useTestCommissionGrid();
      await open(tester);
      await rushToSummary(tester);
      await tester.pumpAndSettle();
      expect(find.text('Tout est bon ?'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      final sent = quotes();
      expect(sent, hasLength(1));
      expect(sent.single.weightKg, 5);
      expect(sent.single.backgroundKey, isNotNull);
    });

    testWidgets('retour rapide 3 → 1 → 4 : le devis part pour la saisie '
        'finale', (tester) async {
      useTestCommissionGrid();
      await open(tester);
      await rushToSummary(tester);
      await tester.pump(const Duration(seconds: 1));
      quotes();

      // Tuile Poids, 6 kg, puis retour au récapitulatif sans attendre.
      await tester.tap(find.byKey(const Key('summary-tile-0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byKey(const Key('weight-field')), '6');
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Suivant'));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tout est bon ?'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      final sent = quotes();
      expect(sent, hasLength(1));
      expect(sent.single.weightKg, 6);
    });

    testWidgets('devis de fond reçu pendant l\'envoi : écarté, le total '
        'reste celui du bouton', (tester) async {
      useTestCommissionGrid();
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      when(() => bidBloc.stream).thenAnswer((_) => states.stream);
      await open(tester);
      await rushToSummary(tester);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      final key = quotes().single.backgroundKey;
      final before = tester
          .widget<Text>(find.byKey(const Key('summary-total-amount')))
          .data;

      await pay(tester);
      verify(
        () => bidBloc.add(any(that: isA<BidCheckoutRequested>())),
      ).called(1);
      states.add(
        BidQuoteLoaded(
          const BidQuoteResponse(
            netEur: 40,
            kgNetEur: 40,
            rate: 0.04,
            commissionEur: 1.6,
            totalEur: 99,
            promoApplied: false,
          ),
          backgroundKey: key,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        tester.widget<Text>(find.byKey(const Key('summary-total-amount'))).data,
        before,
      );
      expect(find.textContaining('99'), findsNothing);
    });
  });

  testWidgets('date limite de remise passée : le bouton final affiche '
      'l\'erreur et n\'envoie rien', (tester) async {
    await open(
      tester,
      announcement: _announcement(
        handoverDeadline: DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        ),
      ),
    );
    await toSummary(tester);

    await pay(tester);

    expect(
      find.text(
        'La date limite de remise des colis de ce trajet est passée. '
        'La demande ne peut plus être acceptée, payée ni renégociée.',
      ),
      findsOneWidget,
    );
    verifyNever(() => bidBloc.add(any(that: isA<BidCheckoutRequested>())));
    verifyNever(() => bidBloc.add(any(that: isA<BidCreateRequested>())));
  });
}
