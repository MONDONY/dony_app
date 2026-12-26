import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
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

import '../../../helpers/l10n_test_helpers.dart';
import 'widgets/create_bid_wizard_test_helpers.dart';

// ── Mocks ─────────────────────────────────────────────────────────────────────

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

class _MockBidPhotosCubit extends MockCubit<List<BidPhotoUpload>>
    implements BidPhotosCubit {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeBidEvent extends Fake implements BidEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

// ── Données de test ──────────────────────────────────────────────────────────

final _announcement = AnnouncementModel(
  id: 'ann-promo-test',
  travelerId: 'traveler-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 8),
  departureTime: '10:00',
  arrivalTime: '22:00',
  pickupAddress: const AddressData(label: 'CDG', lat: 49.0097, lng: 2.5479),
  deliveryAddress: const AddressData(label: 'DSS', lat: 14.7397, lng: -17.4902),
  availableKg: 10.0,
  totalKg: 10.0,
  pricePerKg: 12.0,
  status: 'OPEN',
  bidsCount: 0,
  createdAt: DateTime(2026, 7),
  updatedAt: DateTime(2026, 7),
  acceptedPaymentMethods: {BidPaymentMethod.stripe},
);

const _promoQuote = BidQuoteResponse(
  netEur: 60.0,
  rate: 0.06,
  commissionEur: 3.60,
  totalEur: 63.60,
  promoApplied: true,
  promoLabel: 'Code WELCOME10 : 6 % de réduction',
);

// ── Helpers ───────────────────────────────────────────────────────────────────

void main() {
  // Épingle le taux de commission : ces tests assertent des montants
  // calculés à 12 % (indépendants du défaut kDonyCommissionRateDefault).
  setUpAll(() => setDonyCommissionRate(0.12));
  tearDownAll(() => setDonyCommissionRate(kDonyCommissionRateDefault));

  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockBidBloc bidBloc;
  late _MockPaymentBloc paymentBloc;
  late _MockWalletBloc walletBloc;
  late _MockBidPhotosCubit photosCubit;
  late _MockRecipientBloc recipientBloc;
  late StreamController<BidState> bidStream;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(_FakeBidEvent());
  });

  setUp(() {
    bidStream = StreamController<BidState>.broadcast();
    bidBloc = _MockBidBloc();
    paymentBloc = _MockPaymentBloc();
    walletBloc = _MockWalletBloc();
    photosCubit = _MockBidPhotosCubit();
    recipientBloc = _MockRecipientBloc();

    whenListen(bidBloc, bidStream.stream, initialState: BidInitial());
    whenListen(
      paymentBloc,
      const Stream<PaymentState>.empty(),
      initialState: const PaymentInitial(),
    );
    whenListen(
      walletBloc,
      const Stream<WalletState>.empty(),
      initialState: WalletInitial(),
    );
    whenListen(
      photosCubit,
      const Stream<List<BidPhotoUpload>>.empty(),
      initialState: const <BidPhotoUpload>[],
    );
    stubReadyPhoto(photosCubit);
    whenListen(
      recipientBloc,
      const Stream<RecipientState>.empty(),
      initialState: const RecipientState(),
    );

    // Enregistrement dans getIt
    void register<T extends Object>(T mock) {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
      getIt.registerSingleton<T>(mock);
    }

    register<BidBloc>(bidBloc);
    register<PaymentBloc>(paymentBloc);
    register<WalletBloc>(walletBloc);
    register<BidPhotosCubit>(photosCubit);
    register<RecipientBloc>(recipientBloc);
    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
    getIt.registerSingleton<IContentCategoryRepository>(
      _FakeContentCategoryRepository(),
    );
  });

  tearDown(() async {
    await bidStream.close();
    if (getIt.isRegistered<BidBloc>()) getIt.unregister<BidBloc>();
    if (getIt.isRegistered<PaymentBloc>()) getIt.unregister<PaymentBloc>();
    if (getIt.isRegistered<WalletBloc>()) getIt.unregister<WalletBloc>();
    if (getIt.isRegistered<BidPhotosCubit>()) {
      getIt.unregister<BidPhotosCubit>();
    }
    if (getIt.isRegistered<RecipientBloc>()) getIt.unregister<RecipientBloc>();
    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
  });

  /// App de test avec GoRouter. Depuis le refactor 06a9a2bc (#126),
  /// CreateBidBottomSheet.show() délègue à context.push('/bids/new') vers
  /// l'écran plein CreateBidScreen — la route miroir de lib/app/router.dart
  /// est donc requise ici.
  Widget testApp() {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('open'),
                onPressed: () =>
                    CreateBidBottomSheet.show(ctx, announcement: _announcement),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/bids/new',
          builder: (_, state) => CreateBidScreen(
            announcement: (state.extra! as CreateBidArgs).announcement,
            negotiation: (state.extra! as CreateBidArgs).negotiation,
          ),
        ),
        GoRoute(path: '/bids/:id', builder: (_, _) => const SizedBox()),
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

  /// Ouvre l'écran et parcourt les écrans 1 à 3 (5 kg) jusqu'au
  /// récapitulatif, détail du prix déplié (`PriceBreakdown`).
  Future<void> openSheet(WidgetTester tester, {Size? size}) async {
    tester.view.physicalSize = size ?? const Size(800, 5000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp());
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await goToStep(tester, CreateBidStep.summary);
    await wizardTap(tester, find.byKey(const Key('summary-detail-link')));
  }

  /// « + Code promo » du récapitulatif : la feuille du code s'ouvre.
  Future<void> openPromoSheet(WidgetTester tester) =>
      wizardTap(tester, find.byKey(const Key('summary-promo-link')));

  final promoField = find.byKey(const Key('promo-code-field'));
  final applyButton = find.byKey(const Key('promo-code-apply'));

  // ── 1. Affichage initial du champ ─────────────────────────────────────────

  testWidgets('« + Code promo » du récapitulatif ouvre la feuille CODE PROMO', (
    tester,
  ) async {
    await openSheet(tester);
    expect(find.text('+ Code promo'), findsOneWidget);
    expect(find.text('Code promo (optionnel)'), findsNothing);
    await openPromoSheet(tester);
    expect(find.text('Code promo (optionnel)'), findsOneWidget);
  });

  testWidgets('le champ promo a le placeholder attendu', (tester) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    expect(find.text('Ex: WELCOME10'), findsOneWidget);
  });

  testWidgets('aide sous le champ : code promo, pas code de parrainage', (
    tester,
  ) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    expect(
      find.text('Code promo Yadony (pas un code de parrainage).'),
      findsOneWidget,
    );
  });

  testWidgets('code introuvable : renvoie vers la saisie du code parrain', (
    tester,
  ) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'PARRAIN42');
    await tester.pump();
    await tester.tap(applyButton);
    await tester.pump();

    bidStream.add(
      BidPromoError(const ServerException('not found', 'promo-not-found')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Ce code promo n'existe pas. Vérifiez la saisie et réessayez. "
        "Un code parrain se saisit à l'inscription ou dans Moi › "
        "« J'ai un code parrain ».",
      ),
      findsWidgets,
    );
  });

  testWidgets('le bouton Appliquer est présent', (tester) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    expect(applyButton, findsOneWidget);
  });

  testWidgets('Appliquer / Apply : une ligne, pleine largeur sous le champ, '
      'à 360 dp', (tester) async {
    for (final (english, label, header) in [
      (false, 'Appliquer', 'Code promo (optionnel)'),
      (true, 'Apply', 'Promo code (optional)'),
    ]) {
      if (english) useEnglish();
      await openSheet(tester, size: const Size(360, 800));
      await openPromoSheet(tester);
      expect(find.text(header), findsOneWidget);
      expect(applyButton, findsOneWidget);
      final labelFinder = find.descendant(
        of: applyButton,
        matching: find.text(label),
      );
      final text = tester.widget<Text>(labelFinder);
      expect(text.maxLines, 1);
      expect(text.style?.fontSize, isNull);
      // Une seule ligne de texte, à sa taille (pas de réduction).
      final style = DefaultTextStyle.of(tester.element(labelFinder)).style;
      expect(
        tester.getSize(labelFinder).height,
        lessThan((style.fontSize ?? 14) * 2),
      );
      // Sous le champ, même largeur : le libellé n'est pas à l'étroit.
      expect(
        tester.getRect(applyButton).top,
        greaterThanOrEqualTo(tester.getRect(promoField).bottom),
      );
      expect(
        tester.getSize(applyButton).width,
        greaterThanOrEqualTo(tester.getSize(promoField).width),
      );
      // Libellé non réduit par le FittedBox : largeur affichée = naturelle.
      expect(
        tester.getRect(labelFinder).width,
        moreOrLessEquals(tester.getSize(labelFinder).width, epsilon: 0.01),
      );
      expect(tester.takeException(), isNull);

      // Même hauteur qu'un DonyButton « OK » de même variante.
      final applied = tester.widget<DonyButton>(applyButton);
      final height = tester.getSize(applyButton).height;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: DonyButton(
                key: const Key('ref-ok'),
                label: 'OK',
                onPressed: () {},
                variant: applied.variant,
                flat: applied.flat,
              ),
            ),
          ),
        ),
      );
      expect(height, tester.getSize(find.byKey(const Key('ref-ok'))).height);
    }
  });

  // ── 2. Dispatch de l'événement ───────────────────────────────────────────

  testWidgets('Appliquer dispatche BidQuoteRequested avec le code saisi', (
    tester,
  ) async {
    await openSheet(tester);
    await openPromoSheet(tester);

    // Saisir un code promo
    await tester.enterText(promoField, 'WELCOME10');
    await tester.pump();

    // Tapper Appliquer
    await tester.tap(applyButton);
    await tester.pump();

    // Vérifier que l'événement a été envoyé au BLoC
    verify(
      () => bidBloc.add(
        any(
          that: predicate<BidEvent>(
            (e) =>
                e is BidQuoteRequested &&
                e.promoCode == 'WELCOME10' &&
                e.announcementId == 'ann-promo-test',
          ),
        ),
      ),
    ).called(1);
  });

  // ── 3. Succès — code promo valide ────────────────────────────────────────

  /// Ouvre la feuille, saisit [code] et reçoit [quote].
  Future<void> applyCode(
    WidgetTester tester,
    String code,
    BidQuoteResponse quote,
  ) async {
    await openPromoSheet(tester);
    await tester.enterText(promoField, code);
    await tester.pump();
    await tester.tap(applyButton);
    await tester.pump();
    bidStream.add(BidQuoteLoading());
    await tester.pump();
    bidStream.add(BidQuoteLoaded(quote));
    await tester.pumpAndSettle();
  }

  final promoLine = find.byKey(const Key('summary-promo-applied'));

  testWidgets('code accepté : la feuille se ferme, un message le confirme, le '
      'récapitulatif montre le code, le prix barré et le gain', (tester) async {
    await openSheet(tester);
    await applyCode(tester, 'WELCOME10', _promoQuote);

    expect(promoField, findsNothing);
    final toast = find.byKey(const Key('dony-snackbar-above-modal'));
    expect(
      find.descendant(of: toast, matching: find.text('Code promo appliqué')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: promoLine, matching: find.text('WELCOME10')),
      findsOneWidget,
    );
    // Le code n'est pas répété dans la phrase de la réduction.
    expect(
      find.descendant(of: promoLine, matching: find.text('6 % de réduction')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('summary-original-total')), findsOneWidget);
    expect(find.text('+ Code promo'), findsNothing);
    // Le message s'en va tout seul.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(toast, findsNothing);
    expect(promoLine, findsOneWidget);
  });

  testWidgets('la croix retire le code : plus de réduction, « + Code promo » '
      'revient', (tester) async {
    await openSheet(tester);
    await applyCode(tester, 'WELCOME10', _promoQuote);

    await wizardTap(tester, find.byKey(const Key('summary-promo-remove')));

    expect(promoLine, findsNothing);
    expect(find.byKey(const Key('summary-original-total')), findsNothing);
    expect(find.text('+ Code promo'), findsOneWidget);
    await openPromoSheet(tester);
    expect(tester.widget<TextFormField>(promoField).controller!.text, isEmpty);
  });

  testWidgets('code sans effet sur ce montant : la feuille reste ouverte et le '
      'dit', (tester) async {
    await openSheet(tester);
    await applyCode(
      tester,
      'WELCOME10',
      const BidQuoteResponse(
        netEur: 60,
        kgNetEur: 60,
        rate: 0.12,
        commissionEur: 7.20,
        totalEur: 67.20,
        promoApplied: false,
        promoIneffectiveReason: 'COMMISSION_MINIMUM',
      ),
    );

    expect(promoField, findsOneWidget);
    expect(find.text('Ce code ne change rien sur ce montant'), findsOneWidget);
    expect(promoLine, findsNothing);
  });

  testWidgets('panne pendant la vérification : dite dans la feuille, pas '
      'cachée dessous', (tester) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'WELCOME10');
    await tester.tap(applyButton);
    await tester.pump();
    bidStream.add(BidError(const ServerException('boom')));
    await tester.pumpAndSettle();

    expect(promoField, findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'circle-alert'),
      findsOneWidget,
    );
  });

  // ── 3 bis. Le code part avec la demande, par tous les moyens ─────────────

  Future<BidCheckoutRequested> payByCard(WidgetTester tester) async {
    // `pump` et non `pumpAndSettle` : le bouton tourne pendant l'envoi.
    await tester.tap(find.byKey(const Key('summary-pay-button')));
    await tester.pump();
    return verify(
      () => bidBloc.add(captureAny()),
    ).captured.whereType<BidCheckoutRequested>().single;
  }

  testWidgets('paiement par carte : le code appliqué part avec la demande', (
    tester,
  ) async {
    await openSheet(tester);
    await applyCode(tester, 'WELCOME10', _promoQuote);
    expect((await payByCard(tester)).promoCode, 'WELCOME10');
  });

  testWidgets('texte retouché pendant la vérification : le code vérifié part, '
      'comme le total affiché', (tester) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'WELCOME10');
    await tester.tap(applyButton);
    await tester.pump();
    await tester.enterText(promoField, 'WELCOME1');
    bidStream.add(BidQuoteLoaded(_promoQuote));
    await tester.pumpAndSettle();
    expect(promoLine, findsOneWidget);
    expect((await payByCard(tester)).promoCode, 'WELCOME10');
  });

  testWidgets('code tapé sans « Appliquer » : il ne part pas, le total ne '
      "l'a jamais compté", (tester) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'WELCOME10');
    Navigator.of(tester.element(promoField)).pop();
    await tester.pumpAndSettle();
    expect((await payByCard(tester)).promoCode, isNull);
  });

  testWidgets("code expiré au moment d'envoyer : réduction retirée, le "
      'bouton redevient actif', (tester) async {
    await openSheet(tester);
    await applyCode(tester, 'WELCOME10', _promoQuote);
    await payByCard(tester);

    bidStream.add(
      BidPromoError(const ServerException('expiré', 'promo-expired')),
    );
    await tester.pumpAndSettle();

    expect(promoLine, findsNothing);
    expect(
      tester
          .widget<DonyButton>(find.byKey(const Key('summary-pay-button')))
          .onPressed,
      isNotNull,
    );
  });

  // ── 4. Erreur — code promo invalide ──────────────────────────────────────

  // K3 : `state.error.message` (detail brut du serveur) remplacé par
  // ErrorPresenter.resolve/.show, qui résolvent via ErrorCatalog. Un
  // ServerException générique retombe sur le message « Erreur serveur » du
  // catalogue, jamais sur le texte brut passé au constructeur.
  testWidgets(
    'code invalide → message du catalogue affiché, jamais le detail brut',
    (tester) async {
      await openSheet(tester);
      await openPromoSheet(tester);
      await tester.enterText(promoField, 'BADCODE');
      await tester.pump();
      await tester.tap(applyButton);
      await tester.pump();

      // Le BLoC émet une erreur promo
      bidStream.add(
        BidPromoError(const ServerException('Code promo invalide ou expiré')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Code promo invalide ou expiré'), findsNothing);
      // Deux affichages simultanés du même message résolu : le bandeau en
      // ligne (_quoteNotifier) et le snackbar (ErrorPresenter.show).
      expect(
        find.text(
          "Quelque chose s'est mal passé de notre côté. On regarde ça, "
          'réessayez dans un instant.',
        ),
        findsWidgets,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is DonyIcon && w.name == 'circle-alert',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'en anglais : code invalide affiche le texte anglais du catalogue',
    (tester) async {
      useEnglish();
      await openSheet(tester);
      await openPromoSheet(tester);
      await tester.enterText(promoField, 'BADCODE');
      await tester.pump();
      await tester.tap(applyButton);
      await tester.pump();

      bidStream.add(
        BidPromoError(const ServerException('Code promo invalide ou expiré')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Code promo invalide ou expiré'), findsNothing);
      expect(
        find.text(
          "Something went wrong on our side. We're looking into it. "
          'Try again in a moment.',
        ),
        findsWidgets,
      );
    },
  );

  // ── 5. Chargement ──────────────────────────────────────────────────────────

  testWidgets('indicateur de chargement affiché pendant BidQuoteLoading', (
    tester,
  ) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'WELCOME10');
    await tester.pump();
    await tester.tap(applyButton);
    await tester.pump();

    bidStream.add(BidQuoteLoading());
    await tester.pump();

    // CircularProgressIndicator dans le suffixIcon du champ
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  // ── 6. Changement de code ─────────────────────────────────────────────────

  testWidgets('code retiré puis code refusé : le refus reste dans la feuille', (
    tester,
  ) async {
    await openSheet(tester);
    await applyCode(tester, 'FIRST10', _promoQuote);
    await wizardTap(tester, find.byKey(const Key('summary-promo-remove')));

    await openPromoSheet(tester);
    await tester.enterText(promoField, 'INVALID');
    await tester.tap(applyButton);
    await tester.pump();
    bidStream.add(BidPromoError(const ServerException('Code expiré')));
    await tester.pumpAndSettle();

    expect(promoField, findsOneWidget);
    expect(promoLine, findsNothing);
    expect(find.text('Code expiré'), findsNothing);
    expect(
      find.text(
        "Quelque chose s'est mal passé de notre côté. On regarde ça, "
        'réessayez dans un instant.',
      ),
      findsOneWidget,
    );
  });

  // ── 7. Total reflète la remise promo ─────────────────────────────────────

  testWidgets('promo appliqué → total remisé affiché (ancien barré + nouveau)', (
    tester,
  ) async {
    await openSheet(tester);
    await openPromoSheet(tester);
    await tester.enterText(promoField, 'WELCOME10');
    await tester.pump();
    await tester.tap(applyButton);
    await tester.pump();

    // Devis serveur : net 60 € (5 kg × 12 €/kg), commission de base 12 %
    // affichée, promo → taux final 6 % → total 63,60 €.
    bidStream.add(
      BidQuoteLoaded(
        const BidQuoteResponse(
          netEur: 60.0,
          kgNetEur: 60.0,
          rate: 0.12,
          commissionEur: 7.20,
          totalEur: 63.60,
          promoApplied: true,
          promoLabel: 'Code WELCOME10 : 6 % de réduction',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final totalFinder = find.byKey(const Key('bid-total-amount'));

    // Le total à payer affiché reflète la remise (63,60 €), pas le tarif plein.
    expect(tester.widget<Text>(totalFinder).data, contains('63,60'));
    // L'ancien total (67,20 € = 60 × 1,12) est affiché barré.
    // Une fois à côté du total, une fois dans le détail du prix.
    expect(find.textContaining('67,20'), findsNWidgets(2));
  });

  // ── 7 bis. La devise du devis fait foi ───────────────────────────────────

  testWidgets(
    'le récapitulatif adopte la devise déclarée par le devis, pas celle de '
    "l'annonce",
    (tester) async {
      await openSheet(tester);

      // L'annonce de la fixture ne déclare pas de devise (repli euro) ; le
      // devis serveur, lui, dit XOF : ses montants doivent s'afficher en
      // francs CFA, sans décimales, jamais en euros.
      bidStream.add(
        BidQuoteLoaded(
          const BidQuoteResponse(
            netEur: 39000,
            kgNetEur: 39000,
            rate: 0.12,
            commissionEur: 4680,
            totalEur: 43680,
            promoApplied: false,
            currency: 'XOF',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final totalFinder = find.byKey(const Key('bid-total-amount'));
      final total = tester.widget<Text>(totalFinder).data!;
      expect(total, contains('F CFA'));
      expect(total, isNot(contains('€')));
      expect(total.replaceAll(RegExp(r'\s'), ''), contains('43680'));
    },
  );

  // ── 8. Détail commission + réduction ─────────────────────────────────────

  testWidgets(
    'promo à taux réduit → ligne commission ET ligne réduction affichées',
    (tester) async {
      await openSheet(tester);
      await openPromoSheet(tester);
      await tester.enterText(promoField, 'WELCOME10');
      await tester.pump();
      await tester.tap(applyButton);
      await tester.pump();

      // Le backend affiche toujours la commission au taux de BASE (12 %, non
      // affecté par le promo) — seul le total reflète le taux final réduit
      // (6 % = 12 % − 6 points de promo). Économie réelle affichée séparément :
      // 3,60 € = 60 € net × (0,12 − 0,06).
      bidStream.add(
        BidQuoteLoaded(
          const BidQuoteResponse(
            netEur: 60.0,
            kgNetEur: 60.0,
            rate: 0.12,
            commissionEur: 7.20,
            totalEur: 63.60,
            promoApplied: true,
            promoLabel: 'Code WELCOME10 : 6 % de réduction',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Réduction code promo'), findsOneWidget);
      // Espace insécable entre le montant et le symbole (NumberFormat fr_FR) :
      // match partiel plutôt qu'une chaîne exacte fragile sur l'encodage.
      expect(find.textContaining('3,60'), findsWidgets);
      // Plus aucune ligne « Commission » en addition : les lignes du récap sont
      // déjà exprimées commission comprise, l'ajouter la compterait deux fois.
      expect(find.textContaining('Frais de service Yadony ('), findsNothing);
    },
  );

  testWidgets(
    'promo au même taux que le taux courant → aucune ligne de réduction '
    '(pas de fausse économie affichée)',
    (tester) async {
      await openSheet(tester);
      await openPromoSheet(tester);
      await tester.enterText(promoField, 'WELCOME05');
      await tester.pump();
      await tester.tap(applyButton);
      await tester.pump();

      // Le taux promo (12 %, pinné par ce fichier) égale le taux courant sans
      // promo — c'est exactement le cas WELCOME05 en prod (5 % promo = 5 %
      // taux global depuis le passage 12 %→5 %).
      bidStream.add(
        BidQuoteLoaded(
          const BidQuoteResponse(
            netEur: 60.0,
            kgNetEur: 60.0,
            rate: 0.12,
            commissionEur: 7.20,
            totalEur: 67.20,
            promoApplied: true,
            promoLabel: 'Code WELCOME05 : 0 % de réduction',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Réduction code promo'), findsNothing);

      // Ni le badge "Promo" ni le prix barré ne doivent apparaître : sans
      // eux, "16,80€ barré, 16,80€ final" faisait croire à une remise
      // inexistante (capture utilisateur, WELCOME05 en prod).
      expect(find.text('Promo'), findsNothing);
      // On cible le prix barré lui-même plutôt que de compter les occurrences
      // de « 67,20 » : depuis que les lignes du récap sont exprimées commission
      // comprise, le montant apparaît légitimement deux fois (ligne poids et
      // total), et un simple comptage ne dirait plus rien de la remise.
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.style?.decoration == TextDecoration.lineThrough,
        ),
        findsNothing,
      );
    },
  );

  // ── 9. Le récap est intégralement du point de vue de l'expéditeur ────────

  /// L'expéditeur ne doit jamais voir le net du voyageur : ni le tarif/kg net,
  /// ni le sous-total net. Il voit la somme qu'il remettra — identique en carte
  /// et en espèces, puisqu'en espèces il remet le brut au voyageur et que Yadony
  /// prélève ensuite la commission sur le solde de celui-ci. Le backend applique
  /// déjà la même règle en masquant `pricePerKg` et `totalNetAmountEur`.
  testWidgets('ligne "X kg × Yprix€" affiche le tarif EXPÉDITEUR, commission '
      'comprise — jamais le net du voyageur', (tester) async {
    await openSheet(tester);

    // Poids choisi = 5 kg, prix/kg net voyageur = 12 € (fixture du fichier),
    // commission 12 % → l'expéditeur paie 13,44 €/kg, soit 67,20 € au total.
    // Calcul 100 % local, sans promo.
    expect(find.textContaining('5 kg × 13,44'), findsOneWidget);
    // Le net du voyageur ne doit apparaître nulle part : ni son tarif au kilo
    // (12,00 €), ni son sous-total (60,00 €).
    expect(find.textContaining('5 kg × 12,00'), findsNothing);
    expect(find.textContaining('60,00'), findsNothing);
    // Et plus de ligne « Commission » : elle est comprise dans la ligne
    // ci-dessus, l'afficher en addition la compterait deux fois.
    expect(find.textContaining('Frais de service Yadony ('), findsNothing);

    final totalFinder = find.byKey(const Key('bid-total-amount'));
    expect(tester.widget<Text>(totalFinder).data, contains('67,20'));
  });
}
