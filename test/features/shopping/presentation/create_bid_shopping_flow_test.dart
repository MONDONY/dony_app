import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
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
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/recipient_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_step.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../matching/presentation/widgets/create_bid_wizard_test_helpers.dart';

// Parcours « Faire une demande » d'un achat en ligne, de bout en bout dans
// CreateBidScreen : choix à l'écran 2, « Qu'est-ce que vous achetez ? »,
// écran 3 sans valeur, récapitulatif sans espèces, bloc shopping envoyé sur
// les trois chemins (carte, mobile money, proposition de prix).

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

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockMedia extends Mock implements DonyMediaService {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

late _MockBidBloc _bidBloc;
late _MockPaymentBloc _paymentBloc;
late _MockWalletBloc _walletBloc;
late _MockRecipientBloc _recipientBloc;
late _MockNegotiationBloc _negotiationBloc;
late _MockMedia _media;

/// Repository et cubit réels de la capture du panier, pour simuler un échec
/// d'envoi ou une capture retirée.
late _MockBidRepository _captureRepo;
late BidPhotosCubit _captureCubit;

/// Cubits rendus par `getIt<BidPhotosCubit>()`, dans l'ordre : photos du
/// colis (simulées, une photo prête), puis capture du panier (réelle, sur un
/// repository simulé).
final _photoCubits = <BidPhotosCubit>[];

final _today = DateTime.now();
final _todayDay = DateTime(_today.year, _today.month, _today.day);

AnnouncementModel _trip({
  TransportMode mode = TransportMode.plane,
  Set<BidPaymentMethod> methods = const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
  String currency = 'EUR',
  bool negotiable = false,
  List<AnnouncementGridItemModel> grid = const [],
}) => AnnouncementModel(
  id: 'ann-shop',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: _todayDay.add(const Duration(days: 10)),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 15,
  status: 'ACTIVE',
  transportMode: mode,
  currency: currency,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedPaymentMethods: methods,
  negotiable: negotiable,
  priceGridItems: grid,
);

/// Écran ouvert depuis une page de départ, pour pouvoir le refermer.
Future<void> _openFromLauncher(
  WidgetTester tester,
  AnnouncementModel trip, {
  Map<String, int> initialGridQuantities = const {},
}) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: Builder(
                builder: (inner) => TextButton(
                  onPressed: () => CreateBidBottomSheet.show(
                    inner,
                    announcement: trip,
                    initialGridQuantities: initialGridQuantities,
                  ),
                  child: const Text('Ouvrir'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/bids/new',
            builder: (_, state) {
              final args = state.extra! as CreateBidArgs;
              return CreateBidScreen(
                announcement: args.announcement,
                initialGridQuantities: args.initialGridQuantities,
              );
            },
          ),
        ],
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

/// Le moyen [name] est la carte choisie du récapitulatif (coche affichée).
Finder _selectedPayment(String name) => find.descendant(
  of: find.byKey(Key('summary-pay-$name')),
  matching: find.byKey(const Key('summary-pay-check')),
);

Widget _app(AnnouncementModel trip, {bool negotiation = false}) =>
    MaterialApp.router(
      theme: AppTheme.light(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                CreateBidScreen(announcement: trip, negotiation: negotiation),
          ),
        ],
      ),
    );

Future<void> _open(
  WidgetTester tester,
  AnnouncementModel trip, {
  bool negotiation = false,
}) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(trip, negotiation: negotiation));
  await tester.pumpAndSettle();
}

/// Écran 1 rempli (2 kg), puis l'écran 2.
Future<void> _toParcelStep(WidgetTester tester) async {
  await enterWeight(tester, 2);
  await wizardNext(tester);
}

/// Écran 2 en achat en ligne : Zara, premier contenu, 80, date du jour et
/// capture jointe. Plus de lien du panier (lot 2b, D2).
Future<void> _fillPurchase(WidgetTester tester) async {
  await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
  expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
  await wizardTap(tester, find.byKey(const Key('shopping-merchant-zara')));
  await pickContent(tester);
  await tester.enterText(find.byKey(const Key('shopping-value-field')), '80');
  await tester.pumpAndSettle();
  await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await wizardTap(tester, find.byKey(const Key('shopping-cart-attach')));
}

/// Laisse le message du bas (4 s) se refermer : il couvre « Suivant ».
Future<void> _dismissSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

/// Date au format du back (`yyyy-MM-dd`).
String _isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Écran 3 : destinataire et douane, sans valeur.
Future<void> _fillRecipient(WidgetTester tester) =>
    fillRecipientStep(tester, parcelValue: null);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(BidInitial());
    registerFallbackValue(
      BidCheckoutRequested(
        parcelValue: 1,
        customsRiskAcknowledged: false,
        announcementId: '',
        weightKg: 0,
        description: '',
        contentCategory: '',
      ),
    );
    registerFallbackValue(const PaymentInitial());
    registerFallbackValue(_FakeRecipientEvent());
    registerFallbackValue(const BidNegotiationFetchRequested('fallback'));
    registerFallbackValue(ImageSource.gallery);

    if (!getIt.isRegistered<BidBloc>()) {
      getIt.registerFactory<BidBloc>(() => _bidBloc);
    }
    if (!getIt.isRegistered<PaymentBloc>()) {
      getIt.registerFactory<PaymentBloc>(() => _paymentBloc);
    }
    if (!getIt.isRegistered<WalletBloc>()) {
      getIt.registerFactory<WalletBloc>(() => _walletBloc);
    }
    if (!getIt.isRegistered<BidPhotosCubit>()) {
      getIt.registerFactory<BidPhotosCubit>(() => _photoCubits.removeAt(0));
    }
    if (!getIt.isRegistered<RecipientBloc>()) {
      getIt.registerFactory<RecipientBloc>(() => _recipientBloc);
    }
    if (!getIt.isRegistered<BidNegotiationBloc>()) {
      getIt.registerFactory<BidNegotiationBloc>(() => _negotiationBloc);
    }
    if (!getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.registerFactory<IContentCategoryRepository>(
        _FakeContentCategoryRepository.new,
      );
    }
    if (!getIt.isRegistered<DonyMediaService>()) {
      getIt.registerFactory<DonyMediaService>(() => _media);
    }
    // Images des articles de la sélection : même dépôt simulé que la
    // capture du panier.
    if (!getIt.isRegistered<BidRepository>()) {
      getIt.registerFactory<BidRepository>(() => _captureRepo);
    }
  });

  setUp(() {
    setShoppingConfig(const ShoppingConfig(enabled: true));

    _bidBloc = _MockBidBloc();
    when(() => _bidBloc.state).thenReturn(BidInitial());
    when(() => _bidBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _bidBloc.close()).thenAnswer((_) async {});

    _paymentBloc = _MockPaymentBloc();
    when(() => _paymentBloc.state).thenReturn(const PaymentInitial());
    when(() => _paymentBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _paymentBloc.close()).thenAnswer((_) async {});

    _walletBloc = _MockWalletBloc();
    when(() => _walletBloc.state).thenReturn(WalletInitial());
    when(() => _walletBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _walletBloc.close()).thenAnswer((_) async {});

    final photos = _MockBidPhotosCubit();
    when(() => photos.stream).thenAnswer((_) => const Stream.empty());
    when(() => photos.close()).thenAnswer((_) async {});
    stubReadyPhoto(photos);

    final repo = _captureRepo = _MockBidRepository();
    when(
      () => repo.uploadBidPhoto(any()),
    ).thenAnswer((_) async => 'bids/sender-1/panier.jpg');
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    _photoCubits
      ..clear()
      ..addAll([photos, _captureCubit = BidPhotosCubit(repo, analytics)]);

    _media = _MockMedia();
    when(
      () => _media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/panier.png'));

    _recipientBloc = _MockRecipientBloc();
    when(() => _recipientBloc.state).thenReturn(const RecipientState());
    when(() => _recipientBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _recipientBloc.close()).thenAnswer((_) async {});
    when(() => _recipientBloc.add(any())).thenReturn(null);

    _negotiationBloc = _MockNegotiationBloc();
    when(
      () => _negotiationBloc.state,
    ).thenReturn(const BidNegotiationInitial());
    when(() => _negotiationBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _negotiationBloc.close()).thenAnswer((_) async {});
    when(() => _negotiationBloc.add(any())).thenReturn(null);
  });

  tearDown(resetShoppingFlagForTest);

  /// Événements reçus par le BidBloc simulé (à lire une seule fois par
  /// test : `verify` marque les appels comme vus).
  List<Object?> bidEvents() =>
      verify(() => _bidBloc.add(captureAny())).captured;

  testWidgets('drapeau éteint : l\'écran 2 est celui d\'avant, sans choix', (
    tester,
  ) async {
    resetShoppingFlagForTest();
    await _open(tester, _trip());
    await _toParcelStep(tester);

    expect(find.byType(ParcelStep), findsOneWidget);
    expect(find.byKey(const Key('shopping-choice-online')), findsNothing);
    expect(find.text('Où en est votre colis ?'), findsNothing);
  });

  testWidgets('achat en ligne : « Étape 1 sur 6 : Votre panier » sous la barre '
      'de progression, jusqu\'au récapitulatif', (tester) async {
    await _open(tester, _trip());
    await _toParcelStep(tester);
    // Colis ordinaire : pas d'en-tête du parcours d'achat.
    expect(find.text('Étape 1 sur 6'), findsNothing);

    await _fillPurchase(tester);
    expect(find.text('Étape 1 sur 6'), findsOneWidget);
    expect(find.text('Votre panier'), findsOneWidget);
    // Juste sous la barre de progression : avant le choix « J'ai déjà le
    // colis / Je l'achète en ligne ».
    expect(
      tester.getTopLeft(find.text('Étape 1 sur 6')).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('shopping-choice-online'))).dy,
      ),
    );

    await wizardNext(tester);
    expect(find.byType(RecipientStep), findsOneWidget);
    expect(find.text('Étape 1 sur 6'), findsOneWidget);
    await _fillRecipient(tester);
    await wizardNext(tester);
    expect(find.byType(SummaryStep), findsOneWidget);
    expect(find.text('Étape 1 sur 6'), findsOneWidget);
  });

  testWidgets('retour à « J’ai déjà le colis » : l’en-tête disparaît', (
    tester,
  ) async {
    await _open(tester, _trip());
    await _toParcelStep(tester);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    expect(find.text('Étape 1 sur 6'), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));
    expect(find.text('Étape 1 sur 6'), findsNothing);
  });

  testWidgets('trajet en bateau : option grisée, l\'écran 2 ordinaire reste', (
    tester,
  ) async {
    await _open(tester, _trip(mode: TransportMode.boat));
    await _toParcelStep(tester);

    expect(find.byKey(const Key('shopping-choice-reason')), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    expect(find.byType(ParcelStep), findsOneWidget);
    expect(find.byType(ShoppingPurchaseStep), findsNothing);
  });

  testWidgets('carte : écran 3 sans valeur, récapitulatif sans espèces, '
      'bloc shopping envoyé avec le paiement', (tester) async {
    await _open(tester, _trip());
    await _toParcelStep(tester);

    // Écran 2 vide : boutique, contenu, valeur, date et panier manquent.
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    await wizardNext(tester);
    expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
    expect(find.text('Choisissez la boutique'), findsOneWidget);
    // Sans article, la capture est la seule preuve possible ici.
    expect(find.text('Joignez une capture de votre panier'), findsOneWidget);
    // Plus de champ « Lien du panier ».
    expect(find.byKey(const Key('shopping-cart-link-field')), findsNothing);

    await _fillPurchase(tester);
    await wizardNext(tester);
    expect(find.byType(RecipientStep), findsOneWidget);
    expect(find.byKey(const Key('recipient-step-value-field')), findsNothing);

    await _fillRecipient(tester);
    await wizardNext(tester);
    expect(find.byType(SummaryStep), findsOneWidget);

    expect(find.byKey(const Key('shopping-summary-card')), findsOneWidget);
    expect(find.byKey(const Key('summary-pay-stripe')), findsOneWidget);
    expect(find.byKey(const Key('summary-pay-cash')), findsNothing);
    expect(find.text('Comment réglez-vous le transport ?'), findsOneWidget);
    expect(
      find.text(
        "Vous ne payez pas vos articles tant qu'un voyageur n'a pas accepté.",
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('summary-notice-handover')), findsNothing);

    await wizardPay(tester);

    final events = bidEvents();
    expect(events.whereType<BidCreateRequested>(), isEmpty);
    final checkout = events.whereType<BidCheckoutRequested>().single;
    expect(
      checkout.shopping,
      ShoppingDetails(
        merchantCode: 'zara',
        merchantName: 'Zara',
        expectedDeliveryDate: _todayDay,
        cartCaptureKey: 'bids/sender-1/panier.jpg',
      ),
    );
    expect(checkout.shopping!.toJson(), isNot(contains('cartUrl')));
    expect(checkout.parcelValue, 80);
    // Pas de photo du colis pour un achat en ligne.
    expect(checkout.photoKeys, isNull);
    verify(() => _media.pick(source: ImageSource.gallery)).called(1);
  });

  testWidgets('mobile money (francs CFA) : demande envoyée avec le bloc '
      'shopping, jamais en espèces', (tester) async {
    await _open(
      tester,
      _trip(
        methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
        currency: 'XOF',
      ),
    );
    await _toParcelStep(tester);
    await _fillPurchase(tester);
    await wizardNext(tester);
    await _fillRecipient(tester);
    await wizardNext(tester);

    expect(find.byKey(const Key('summary-pay-cash')), findsNothing);
    expect(find.byKey(const Key('summary-pay-mobileMoney')), findsOneWidget);
    expect(find.text('Envoyer ma demande'), findsOneWidget);

    await wizardPay(tester);

    final create = bidEvents().whereType<BidCreateRequested>().single;
    expect(create.paymentMethod, BidPaymentMethod.mobileMoney);
    expect(create.shopping?.merchantCode, 'zara');
    expect(create.shopping?.cartUrl, isNull);
    expect(create.shopping?.cartCaptureKey, 'bids/sender-1/panier.jpg');
  });

  testWidgets('proposition de prix : bloc shopping avec la proposition', (
    tester,
  ) async {
    await _open(tester, _trip(negotiable: true), negotiation: true);
    await _toParcelStep(tester);
    await _fillPurchase(tester);
    await wizardNext(tester);
    await _fillRecipient(tester);
    await wizardNext(tester);

    expect(find.byKey(const Key('summary-pay-cash')), findsNothing);
    await wizardPay(tester);

    final propose = verify(
      () => _negotiationBloc.add(captureAny()),
    ).captured.whereType<BidNegotiationProposeRequested>().single;
    expect(propose.shopping?.merchantName, 'Zara');
    expect(propose.paymentMethod, BidPaymentMethod.stripe);
    expect(propose.photoKeys, isNull);
  });

  testWidgets('proposition de prix refusée sur un article (422) : message '
      'neutre, retour à l’écran 2', (tester) async {
    final states = StreamController<BidNegotiationState>.broadcast();
    addTearDown(states.close);
    when(() => _negotiationBloc.stream).thenAnswer((_) => states.stream);
    await _open(tester, _trip(negotiable: true), negotiation: true);
    await _toParcelStep(tester);
    await _fillPurchase(tester);
    await wizardNext(tester);
    await _fillRecipient(tester);
    await wizardNext(tester);
    await wizardPay(tester);

    states.add(
      const BidNegotiationError(
        ValidationException(
          'Validation failed',
          code: 'shopping-invalid-item-url',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Certains articles de votre sélection ne peuvent pas partir. '
        'Retirez-les, puis réessayez.',
      ),
      findsOneWidget,
    );
    expect(find.text('Validation failed'), findsNothing);
    expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
  });

  testWidgets('retour au colis ordinaire : les espèces reviennent, rien '
      'd\'achat ne part', (tester) async {
    await _open(tester, _trip());
    await _toParcelStep(tester);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));
    expect(find.byType(ParcelStep), findsOneWidget);

    await pickContent(tester);
    await wizardNext(tester);
    await fillRecipientStep(tester);
    await wizardNext(tester);
    expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
    expect(find.byKey(const Key('shopping-summary-card')), findsNothing);
    // La carte, moyen par défaut du parcours ordinaire, reste choisie.
    expect(_selectedPayment('stripe'), findsOneWidget);
    expect(_selectedPayment('cash'), findsNothing);

    await wizardPay(tester);
    final checkout = bidEvents().whereType<BidCheckoutRequested>().single;
    expect(checkout.shopping, isNull);
    expect(checkout.photoKeys, ['bids/photo-1.jpg']);
  });

  testWidgets('aller-retour sur un trajet Mobile Money + espèces : les '
      'espèces, choix par défaut, sont de nouveau choisies et envoyées', (
    tester,
  ) async {
    await _open(
      tester,
      _trip(
        methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
        currency: 'XOF',
      ),
    );
    await _toParcelStep(tester);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));

    await pickContent(tester);
    await wizardNext(tester);
    await fillRecipientStep(tester);
    await wizardNext(tester);
    expect(find.byType(SummaryStep), findsOneWidget);
    expect(_selectedPayment('cash'), findsOneWidget);
    expect(_selectedPayment('mobileMoney'), findsNothing);

    await wizardPay(tester);
    final create = bidEvents().whereType<BidCreateRequested>().single;
    expect(create.paymentMethod, BidPaymentMethod.cash);
    expect(create.shopping, isNull);
  });

  testWidgets('aller-retour sans rien saisir : la croix ferme sans demander '
      'de confirmation', (tester) async {
    // Article prérempli : l'écran 1 est complet sans aucune saisie.
    await _openFromLauncher(
      tester,
      _trip(
        methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
        currency: 'XOF',
        grid: const [
          AnnouncementGridItemModel(
            id: 'g-1',
            label: 'Valise',
            unitPriceDisplay: 20000,
          ),
        ],
      ),
      initialGridQuantities: const {'g-1': 1},
    );
    await wizardNext(tester);
    expect(find.byType(ParcelStep), findsOneWidget);
    await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
    await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(find.text('Quitter sans enregistrer ?'), findsNothing);
    expect(find.byType(CreateBidScreen), findsNothing);
  });

  testWidgets('capture du panier non envoyée : message, « Suivant » bloqué', (
    tester,
  ) async {
    when(
      () => _captureRepo.uploadBidPhoto(any()),
    ).thenAnswer((_) async => throw Exception('réseau'));
    await _open(tester, _trip());
    await _toParcelStep(tester);
    await _fillPurchase(tester);

    expect(
      find.text('La capture n\'est pas partie. Joignez-la de nouveau.'),
      findsOneWidget,
    );
    await wizardNext(tester);
    expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
    expect(find.byType(RecipientStep), findsNothing);
    // Le cadre du panier le redit.
    expect(
      find.text('La capture n\'est pas partie. Joignez-la de nouveau.'),
      findsNWidgets(2),
    );
  });

  testWidgets('achat incomplet au moment d\'envoyer : message, rien ne part, '
      'retour à l\'écran 2', (tester) async {
    await _open(tester, _trip());
    await _toParcelStep(tester);
    await _fillPurchase(tester);
    await wizardNext(tester);
    await _fillRecipient(tester);
    await wizardNext(tester);
    expect(find.byType(SummaryStep), findsOneWidget);

    // La capture disparaît entre l'écran 2 et l'envoi.
    for (final upload in _captureCubit.state) {
      _captureCubit.remove(upload.localId);
    }
    await tester.pump();

    await wizardPay(tester);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Votre achat est incomplet. Vérifiez la boutique, la date et la '
        'capture du panier.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
    verifyNever(() => _bidBloc.add(any()));
  });

  group('brouillon de panier (« Trouver un voyageur » de la vitrine)', () {
    const captureHint =
        'Prenez une capture de votre panier, puis joignez-la ici.';

    ShoppingSelectionItem item({
      String localId = 'item-1',
      String name = 'Robe midi satinée',
      double? price = 39.95,
      String url = 'https://www.zara.com/fr/fr/robe-p1.html',
      String? image,
      int quantity = 1,
      String? options,
    }) => ShoppingSelectionItem(
      localId: localId,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: name,
      priceAmount: price,
      priceCurrency: price == null ? null : 'EUR',
      productUrl: Uri.parse(url),
      imageSourceUrl: null,
      localImagePath: image,
      source: ShoppingItemSource.page,
      addedAt: DateTime(2026, 12, 14, 10),
      quantity: quantity,
      options: options,
    );

    ShoppingCartDraft draft({
      String? code = 'zara',
      String? name = 'Zara',
      List<ShoppingSelectionItem>? items,
    }) => ShoppingCartDraft(
      merchantKey: code ?? 'shop.example.com',
      merchantCode: code,
      merchantName: name,
      items:
          items ??
          [
            ShoppingSelectionItem(
              localId: 'item-1',
              merchantKey: code ?? 'shop.example.com',
              merchantCode: code,
              merchantName: name ?? 'shop.example.com',
              name: 'Robe midi satinée',
              priceAmount: 39.95,
              priceCurrency: 'EUR',
              productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
              imageSourceUrl: null,
              source: ShoppingItemSource.page,
              addedAt: DateTime(2026, 12, 14, 10),
            ),
          ],
      createdAt: DateTime(2026, 12, 14, 10),
    );

    tearDown(() {
      ShoppingCartDraftStore.clear();
      ShoppingSelectionStore.clear();
    });

    /// Écran 2 d'un achat prérempli : contenu, valeur, date et capture.
    Future<void> completePrefilled(WidgetTester tester) async {
      await pickContent(tester);
      await tester.enterText(
        find.byKey(const Key('shopping-value-field')),
        '80',
      );
      await tester.pumpAndSettle();
      await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await wizardTap(tester, find.byKey(const Key('shopping-cart-attach')));
    }

    testWidgets('trajet éligible : « Je l’achète en ligne » présélectionné, '
        'boutique et articles préremplis, jamais de lien de panier, capture '
        'facultative', (tester) async {
      ShoppingCartDraftStore.set(draft());
      await _open(tester, _trip());
      await _toParcelStep(tester);

      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      expect(find.text('Étape 1 sur 6'), findsOneWidget);
      expect(
        tester
            .widget<ParcelChoiceChip>(
              find.byKey(const Key('shopping-merchant-zara')),
            )
            .selected,
        isTrue,
      );
      expect(find.byKey(const Key('shopping-cart-link-field')), findsNothing);
      expect(find.text('Articles de votre sélection'), findsOneWidget);
      expect(find.text('Robe midi satinée'), findsOneWidget);
      expect(find.text('Capture du panier (facultatif)'), findsOneWidget);
      expect(find.text(captureHint), findsNothing);

      // Sans capture, « Suivant » passe : l'article suffit (D2).
      await pickContent(tester);
      await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
      await _fillRecipient(tester);
      await wizardNext(tester);
      await wizardPay(tester);

      final checkout = bidEvents().whereType<BidCheckoutRequested>().single;
      expect(
        checkout.shopping,
        ShoppingDetails(
          merchantCode: 'zara',
          merchantName: 'Zara',
          expectedDeliveryDate: _todayDay,
          items: const [
            ShoppingItemDetails(
              name: 'Robe midi satinée',
              priceAmount: 39.95,
              priceCurrency: 'EUR',
              productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
              merchantCode: 'zara',
            ),
          ],
        ),
      );
      // Valeur suggérée : le prix de l'article.
      expect(checkout.parcelValue, 39.95);
      verifyNever(() => _media.pick(source: any(named: 'source')));
    });

    testWidgets('request body carries shopping.items', (tester) async {
      final tmp = Directory.systemTemp.createTempSync('shopping_flow_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final robe = File('${tmp.path}/item-1.jpg')
        ..writeAsBytesSync(const [0xFF, 0xD8, 0xFF, 0xE0]);
      when(
        () => _captureRepo.uploadBidPhoto(robe.path),
      ).thenAnswer((_) async => 'bids/sender-1/robe.jpg');
      ShoppingCartDraftStore.set(
        draft(
          items: [
            item(image: robe.path),
            item(
              localId: 'item-2',
              name: 'Sac cabas',
              price: null,
              url: 'https://www.zara.com/fr/fr/sac-p2.html#avis',
            ),
          ],
        ),
      );
      await _open(tester, _trip());
      await _toParcelStep(tester);
      await completePrefilled(tester);
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      await wizardPay(tester);

      final checkout = bidEvents().whereType<BidCheckoutRequested>().single;
      expect(checkout.shopping!.toJson(), {
        'merchantName': 'Zara',
        'merchantCode': 'zara',
        'expectedDeliveryDate': _isoDay(_todayDay),
        'cartCaptureKey': 'bids/sender-1/panier.jpg',
        'purchaser': 'SENDER',
        'items': [
          {
            'name': 'Robe midi satinée',
            'priceAmount': 39.95,
            'priceCurrency': 'EUR',
            'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
            'imageKey': 'bids/sender-1/robe.jpg',
            'quantity': 1,
            'merchantCode': 'zara',
          },
          {
            'name': 'Sac cabas',
            'productUrl': 'https://www.zara.com/fr/fr/sac-p2.html',
            'quantity': 1,
            'merchantCode': 'zara',
          },
        ],
      });
      verify(() => _captureRepo.uploadBidPhoto(robe.path)).called(1);
    });

    testWidgets('request body keeps the merchant price and currency', (
      tester,
    ) async {
      ActiveRates.setServerRates({'XOF': 655.957});
      debugShoppingReaderCurrency = () => SupportedCurrency.xof;
      addTearDown(() {
        ActiveRates.resetForTest();
        debugShoppingReaderCurrency = null;
      });
      ShoppingCartDraftStore.set(
        draft(items: [item(quantity: 2, options: 'M, bleu')]),
      );
      await _open(tester, _trip());
      await _toParcelStep(tester);

      // Écran 2 : le lecteur voit son prix et la quantité, sans crayon.
      String plain(String s) => s.replaceAll(RegExp('[\u00A0\u202F]'), ' ');
      expect(find.text('Quantité 2 · M, bleu'), findsOneWidget);
      expect(
        tester
            .widgetList<Text>(find.byType(Text))
            .any((t) => plain(t.data ?? '') == '≈ 26 205 F CFA (39,95 €)'),
        isTrue,
      );
      expect(
        find.byKey(const Key('shopping-request-edit-item-1')),
        findsNothing,
      );

      await pickContent(tester);
      await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      // Récapitulatif : valeur pour le lecteur, avec « ≈ ».
      expect(
        tester
            .widgetList<Text>(find.byType(Text))
            .any(
              (t) => plain(
                t.data ?? '',
              ).startsWith('Achat en ligne Zara · ≈ 52 411 F CFA ('),
            ),
        isTrue,
      );
      expect(find.text('1 article de votre sélection · 2 pièces'), findsOne);
      await wizardPay(tester);

      final checkout = bidEvents().whereType<BidCheckoutRequested>().single;
      final items = checkout.shopping!.toJson()['items']! as List<Object?>;
      expect(items.single, {
        'name': 'Robe midi satinée',
        'priceAmount': 39.95,
        'priceCurrency': 'EUR',
        'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
        'quantity': 2,
        'options': 'M, bleu',
        'merchantCode': 'zara',
      });
      // Valeur suggérée : quantité × prix, dans la devise du trajet.
      expect(checkout.parcelValue, 79.9);
    });

    testWidgets('value prefilled only when empty', (tester) async {
      ShoppingCartDraftStore.set(
        draft(
          items: [
            item(),
            item(
              localId: 'item-2',
              name: 'Sac cabas',
              price: 20.05,
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      await _open(tester, _trip());
      await _toParcelStep(tester);

      String valueText() => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('shopping-value-field')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;

      // Somme des prix des articles, dans la devise du trajet.
      expect(valueText(), '60');

      // Une valeur saisie n'est jamais écrasée.
      await tester.enterText(
        find.byKey(const Key('shopping-value-field')),
        '75',
      );
      await tester.pumpAndSettle();
      await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));
      await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
      expect(valueText(), '75');

      // Vidée, elle revient au passage suivant en achat en ligne.
      await tester.enterText(find.byKey(const Key('shopping-value-field')), '');
      await tester.pumpAndSettle();
      await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));
      await wizardTap(tester, find.byKey(const Key('shopping-choice-online')));
      expect(valueText(), '60');
    });

    testWidgets('un prix manquant ou dans une autre devise : rien de '
        'prérempli', (tester) async {
      ShoppingCartDraftStore.set(
        draft(
          items: [
            item(),
            item(
              localId: 'item-2',
              name: 'Sac cabas',
              price: null,
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      await _open(tester, _trip());
      await _toParcelStep(tester);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('shopping-value-field')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        isEmpty,
      );
    });

    testWidgets('photos des articles en cours d’envoi : « Suivant » attend', (
      tester,
    ) async {
      final tmp = Directory.systemTemp.createTempSync('shopping_flow_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final robe = File('${tmp.path}/item-1.jpg')
        ..writeAsBytesSync(const [0xFF, 0xD8, 0xFF, 0xE0]);
      final upload = Completer<String>();
      when(
        () => _captureRepo.uploadBidPhoto(robe.path),
      ).thenAnswer((_) => upload.future);
      ShoppingCartDraftStore.set(draft(items: [item(image: robe.path)]));
      await _open(tester, _trip());
      await _toParcelStep(tester);
      await pickContent(tester);
      await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await wizardNext(tester);
      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      expect(find.text("Les photos des articles s'envoient"), findsWidgets);

      upload.complete('bids/sender-1/robe.jpg');
      await tester.pumpAndSettle();
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
    });

    testWidgets('422 sur un article : message neutre, retour à l’écran 2, '
        'aucun texte technique', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      when(() => _bidBloc.stream).thenAnswer((_) => states.stream);
      ShoppingCartDraftStore.set(draft());
      await _open(tester, _trip());
      await _toParcelStep(tester);
      await completePrefilled(tester);
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      expect(find.byType(SummaryStep), findsOneWidget);
      await wizardPay(tester);

      states.add(
        BidError(
          const ValidationException(
            'Validation failed',
            code: 'validation',
            errors: {
              'shopping.items[0].name': ['size must be between 1 and 200'],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Certains articles de votre sélection ne peuvent pas partir. '
          'Retirez-les, puis réessayez.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('size must be'), findsNothing);
      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
    });

    testWidgets('back ancien (sans articles) : articles sans capture, 422 '
        'shopping-cart-proof-required, la capture redevient obligatoire, '
        '« Suivant » attend la capture, puis la demande repart', (
      tester,
    ) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      when(() => _bidBloc.stream).thenAnswer((_) => states.stream);
      ShoppingCartDraftStore.set(draft());
      await _open(tester, _trip());
      await _toParcelStep(tester);
      // Articles seuls, sans capture : la demande part (D2).
      await pickContent(tester);
      await wizardTap(tester, find.byKey(const Key('shopping-delivery-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      await wizardPay(tester);

      // Le back ancien ignore `items` : pas de preuve à ses yeux.
      states.add(
        BidError(
          const ValidationException(
            'Joignez le lien ou une capture de votre panier.',
            code: 'shopping-cart-proof-required',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      // Message du snack et cadre orange de la capture, signalé d'office.
      expect(
        find.text('Joignez aussi une capture de votre panier'),
        findsNWidgets(2),
      );
      expect(
        find.text('Joignez le lien ou une capture de votre panier.'),
        findsNothing,
      );
      expect(find.text('Articles de votre sélection'), findsOneWidget);
      expect(find.text('Capture du panier (facultatif)'), findsNothing);
      expect(find.textContaining('obligatoire'), findsOneWidget);
      await _dismissSnack(tester);

      // Sans capture, « Suivant » ne passe plus (plus de boucle de 422).
      await wizardNext(tester);
      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      expect(find.byType(RecipientStep), findsNothing);
      expect(
        find.text('Joignez aussi une capture de votre panier'),
        findsOneWidget,
      );

      // La capture jointe débloque l'écran.
      await wizardTap(tester, find.byKey(const Key('shopping-cart-attach')));
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
      await wizardNext(tester);
      await wizardPay(tester);

      final checkouts = bidEvents().whereType<BidCheckoutRequested>().toList();
      expect(checkouts, hasLength(2));
      expect(checkouts.first.shopping!.cartCaptureKey, isNull);
      expect(checkouts.last.shopping!.items, hasLength(1));
      expect(
        checkouts.last.shopping!.cartCaptureKey,
        'bids/sender-1/panier.jpg',
      );
    });

    testWidgets('422 shopping-cart-proof-required sans article : « Joignez '
        'une capture de votre panier », jamais « Ajoutez au moins un '
        'article »', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      when(() => _bidBloc.stream).thenAnswer((_) => states.stream);
      await _open(tester, _trip());
      await _toParcelStep(tester);
      await _fillPurchase(tester);
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      await wizardPay(tester);

      states.add(
        BidError(
          const ValidationException(
            'Joignez une preuve',
            code: 'shopping-cart-proof-required',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      expect(find.text('Joignez une capture de votre panier'), findsOneWidget);
      expect(
        find.text('Ajoutez au moins un article ou une capture du panier'),
        findsNothing,
      );
      await _dismissSnack(tester);

      // Capture retirée : « Suivant » attend, le cadre le redit.
      await wizardTap(tester, find.byKey(const Key('shopping-cart-remove')));
      await wizardNext(tester);
      expect(find.byType(ShoppingPurchaseStep), findsOneWidget);
      expect(find.byType(RecipientStep), findsNothing);
      expect(find.text('Joignez une capture de votre panier'), findsWidgets);

      await wizardTap(tester, find.byKey(const Key('shopping-cart-attach')));
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
    });

    testWidgets('brouillon avec des articles : rien dans shopping.cartUrl ; '
        'espèces jamais choisies, même par défaut', (tester) async {
      ShoppingCartDraftStore.set(draft());
      // Espèces : moyen par défaut du parcours ordinaire de ce trajet.
      await _open(
        tester,
        _trip(
          methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
          currency: 'XOF',
        ),
      );
      await _toParcelStep(tester);
      expect(find.byKey(const Key('shopping-cart-link-field')), findsNothing);
      await completePrefilled(tester);
      await wizardNext(tester);
      await _fillRecipient(tester);
      await wizardNext(tester);
      expect(find.byKey(const Key('summary-pay-cash')), findsNothing);
      expect(_selectedPayment('mobileMoney'), findsOneWidget);
      await wizardPay(tester);

      final create = bidEvents().whereType<BidCreateRequested>().single;
      expect(create.paymentMethod, BidPaymentMethod.mobileMoney);
      expect(create.shopping?.merchantCode, 'zara');
      expect(create.shopping?.cartUrl, isNull);
      expect(create.shopping?.cartCaptureKey, 'bids/sender-1/panier.jpg');
    });

    testWidgets('trajet non éligible : option grisée comme au lot 1, '
        'brouillon conservé', (tester) async {
      final kept = draft();
      ShoppingCartDraftStore.set(kept);
      await _open(tester, _trip(mode: TransportMode.boat));
      await _toParcelStep(tester);

      expect(find.byKey(const Key('shopping-choice-reason')), findsOneWidget);
      expect(find.byType(ParcelStep), findsOneWidget);
      expect(find.byType(ShoppingPurchaseStep), findsNothing);

      // La demande se ferme : le brouillon attend un trajet éligible.
      await tester.pumpWidget(const SizedBox());
      expect(ShoppingCartDraftStore.current, same(kept));
    });

    testWidgets('sans brouillon : écran 2 ordinaire, rien de choisi', (
      tester,
    ) async {
      await _open(tester, _trip());
      await _toParcelStep(tester);
      expect(find.byType(ParcelStep), findsOneWidget);
      expect(find.byType(ShoppingPurchaseStep), findsNothing);
      expect(find.text('Étape 1 sur 6'), findsNothing);
    });

    testWidgets('« J’ai déjà le colis » : demande ordinaire, sans rien du '
        'brouillon, qui est vidé à la fermeture', (tester) async {
      ShoppingCartDraftStore.set(draft());
      await _open(tester, _trip());
      await _toParcelStep(tester);
      await wizardTap(tester, find.byKey(const Key('shopping-choice-have')));
      expect(find.byType(ParcelStep), findsOneWidget);
      // Le choix seul n'efface rien : l'expéditeur peut revenir en arrière.
      expect(ShoppingCartDraftStore.current, isNotNull);

      await pickContent(tester);
      await wizardNext(tester);
      await fillRecipientStep(tester);
      await wizardNext(tester);
      expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
      expect(_selectedPayment('stripe'), findsOneWidget);
      await wizardPay(tester);

      // Même corps qu'une demande ordinaire sans brouillon.
      final checkout = bidEvents().whereType<BidCheckoutRequested>().single;
      expect(checkout.shopping, isNull);
      expect(checkout.photoKeys, ['bids/photo-1.jpg']);

      await tester.pumpWidget(const SizedBox());
      expect(ShoppingCartDraftStore.current, isNull);
    });

    testWidgets('achat en ligne fermé sans envoi : aucune confirmation, '
        'brouillon gardé pour un autre voyageur', (tester) async {
      final kept = draft();
      ShoppingCartDraftStore.set(kept);
      await _openFromLauncher(tester, _trip());

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();

      expect(find.text('Quitter sans enregistrer ?'), findsNothing);
      expect(find.byType(CreateBidScreen), findsNothing);
      expect(ShoppingCartDraftStore.current, same(kept));
    });

    testWidgets('demande envoyée : brouillon vidé', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      when(() => _bidBloc.stream).thenAnswer((_) => states.stream);
      ShoppingCartDraftStore.set(draft());
      ShoppingSelectionStore.add(draft().items.single);
      await _openFromLauncher(tester, _trip());

      states.add(
        BidCreated(
          BidModel(
            id: 'bid-shop-1',
            announcementId: 'ann-shop',
            senderId: 'sender-1',
            weightKg: 2,
            status: 'PENDING',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(ShoppingCartDraftStore.current, isNull);
      // L'article parti quitte la sélection.
      expect(ShoppingSelectionStore.items, isEmpty);
    });
  });

  testWidgets('422 shopping-delivery-too-late : le détail du back, avec le '
      'nombre de jours, est affiché', (tester) async {
    whenListen(
      _bidBloc,
      Stream<BidState>.fromIterable([
        BidError(
          const ValidationException(
            "Avancez la date de livraison d'au moins 3 jours.",
            code: 'shopping-delivery-too-late',
          ),
        ),
      ]),
      initialState: BidInitial(),
    );
    await _open(tester, _trip());
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text("Avancez la date de livraison d'au moins 3 jours."),
      findsOneWidget,
    );
  });
}
