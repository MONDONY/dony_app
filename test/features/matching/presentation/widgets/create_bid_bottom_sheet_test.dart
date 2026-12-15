import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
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
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'create_bid_wizard_test_helpers.dart';

// Formulaire « Faire une demande » (CreateBidScreen) depuis le lot 3
// Shopping : l'achat en ligne n'y passe plus (« Ma sélection » →
// « Voyageurs pour votre commande » → « Proposer ma commande »). Même
// drapeau allumé, sur un trajet en avion qui recevait un achat en ligne,
// l'écran 2 est celui du colis ordinaire, et aucun chemin (carte, espèces,
// mobile money, proposition de prix) n'envoie de bloc `shopping`.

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

late _MockBidRepository _bidRepo;

/// Cubits rendus par `getIt<BidPhotosCubit>()` : photos du colis (simulées,
/// une photo prête). Une seconde demande ferait échouer le test.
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

/// Aucune trace de l'ancien achat en ligne à l'écran 2.
void _expectNoBuyOnline() {
  expect(find.byType(ParcelStep), findsOneWidget);
  for (final key in [
    'shopping-choice-online',
    'shopping-choice-reason',
    'shopping-merchant-zara',
    'shopping-delivery-date',
    'shopping-cart-attach',
  ]) {
    expect(find.byKey(Key(key)), findsNothing, reason: key);
  }
  expect(find.text("Je l'achète en ligne"), findsNothing);
  expect(find.text('Où en est votre colis ?'), findsNothing);
}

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
    // Lu par l'ancien chemin pour téléverser les images des articles :
    // enregistré pour qu'un retour de ce chemin se voie (aucun appel).
    if (!getIt.isRegistered<BidRepository>()) {
      getIt.registerFactory<BidRepository>(() => _bidRepo);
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

    _bidRepo = _MockBidRepository();
    _photoCubits
      ..clear()
      ..add(photos);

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

  testWidgets('classic sheet has no buy-online choice even flag on', (
    tester,
  ) async {
    // Drapeau allumé, trajet en avion, carte acceptée, départ dans 10 jours :
    // le trajet recevait « Je l'achète en ligne » avant le lot 3.
    await _open(tester, _trip());
    await goToStep(tester, CreateBidStep.parcel);

    _expectNoBuyOnline();
    // La photo du colis reste demandée (aucune capture de panier à la place).
    expect(find.text('Choisissez la boutique'), findsNothing);
  });

  testWidgets('a pending selection never pre-fills the classic sheet', (
    tester,
  ) async {
    ShoppingSelectionStore.add(
      ShoppingSelectionItem(
        localId: 'z1',
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        name: 'Robe',
        productUrl: Uri.parse('https://www.zara.com/fr/robe.html'),
        priceAmount: 30,
        priceCurrency: 'EUR',
        imageSourceUrl: null,
        source: ShoppingItemSource.page,
        addedAt: DateTime(2026, 12, 15),
      ),
    );
    addTearDown(ShoppingSelectionStore.clear);
    await _open(tester, _trip());
    await goToStep(tester, CreateBidStep.parcel);

    _expectNoBuyOnline();
    expect(find.text('Robe'), findsNothing);
    verifyNever(() => _bidRepo.uploadBidPhoto(any()));
  });

  testWidgets('fixed price card still opens payment after submit', (
    tester,
  ) async {
    await _open(tester, _trip());
    await goToStep(tester, CreateBidStep.summary);

    // Récapitulatif d'un colis ordinaire : espèces proposées, avis de la
    // remise en main propre, question habituelle.
    expect(find.byKey(const Key('summary-pay-stripe')), findsOneWidget);
    expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
    expect(find.byKey(const Key('summary-notice-handover')), findsOneWidget);
    expect(find.byKey(const Key('shopping-summary-card')), findsNothing);
    expect(find.text('Comment réglez-vous le transport ?'), findsNothing);

    await wizardPay(tester);

    final events = bidEvents();
    expect(events.whereType<BidCreateRequested>(), isEmpty);
    final checkout = events.whereType<BidCheckoutRequested>().single;
    expect(checkout.photoKeys, ['bids/photo-1.jpg']);
    expect(checkout.parcelValue, 120);
  });

  testWidgets('cash and mobile money paths unchanged', (tester) async {
    await _open(
      tester,
      _trip(
        methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
        currency: 'XOF',
      ),
    );
    await goToStep(tester, CreateBidStep.summary);

    expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
    expect(find.byKey(const Key('summary-pay-mobileMoney')), findsOneWidget);

    await wizardChoosePayment(tester, 'cash');
    await wizardPay(tester);

    final create = bidEvents().whereType<BidCreateRequested>().single;
    expect(create.paymentMethod, BidPaymentMethod.cash);
    expect(create.photoKeys, ['bids/photo-1.jpg']);
  });

  testWidgets('mobile money request is an ordinary parcel', (tester) async {
    await _open(
      tester,
      _trip(
        methods: const {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
        currency: 'XOF',
      ),
    );
    await goToStep(tester, CreateBidStep.summary);
    await wizardChoosePayment(tester, 'mobileMoney');
    await wizardPay(tester);

    final create = bidEvents().whereType<BidCreateRequested>().single;
    expect(create.paymentMethod, BidPaymentMethod.mobileMoney);
    expect(create.photoKeys, ['bids/photo-1.jpg']);
  });

  testWidgets('price proposal keeps the parcel photo, no shopping step', (
    tester,
  ) async {
    await _open(tester, _trip(negotiable: true), negotiation: true);
    await goToStep(
      tester,
      CreateBidStep.parcel,
      fillWeight: (t) => enterWeight(t, 2),
    );
    _expectNoBuyOnline();
  });
}
