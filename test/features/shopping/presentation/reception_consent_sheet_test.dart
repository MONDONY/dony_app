import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_consent_test_helpers.dart'
    show deliveryPhoneField, deliveryPhoneText, setPhoneHidden;

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockPickupAddressRepository extends Mock
    implements PickupAddressRepository {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _home = PickupAddress(
  id: 'addr-1',
  label: 'Maison',
  street: '24 rue des Pyrénées',
  postalCode: '75020',
  city: 'Paris',
  country: 'FR',
  isDefault: true,
);

const _office = PickupAddress(
  id: 'addr-2',
  label: 'Bureau',
  street: '8 avenue de France',
  postalCode: '75013',
  city: 'Paris',
  country: 'FR',
  isDefault: false,
);

const _traveler = UserModel(
  id: 'trav-1',
  firstName: 'Moussa',
  lastName: 'Koné',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

/// Le même, avec un numéro vérifié.
final _withPhone = _traveler.copyWith(phoneNumber: '+33612345678');

final _confirm = find.byKey(const Key('shopping-consent-confirm'));
final _title = find.text('Où voulez-vous recevoir ce colis ?');

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

void main() {
  late _MockShoppingRepository shopping;
  late _MockPickupAddressRepository addresses;
  late List<bool> results;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(const ReceptionConsentInput(recipientName: 'x'));
  });

  setUp(() async {
    resetShoppingConsentMemory();
    DonySnackbar.clearDedup();
    shopping = _MockShoppingRepository();
    addresses = _MockPickupAddressRepository();
    results = [];
    when(() => addresses.getAll()).thenAnswer((_) async => [_office, _home]);
    when(() => shopping.recordConsent(any(), any())).thenAnswer((_) async {});
    await getIt.reset();
    getIt
      ..registerSingleton<ShoppingRepository>(shopping)
      ..registerFactory<ShoppingConsentCubit>(
        () => ShoppingConsentCubit(shopping),
      )
      ..registerFactory<PickupAddressBloc>(() => PickupAddressBloc(addresses));
  });

  tearDown(() => getIt.reset());

  /// Monte un bouton qui lance [action] et note son résultat.
  Future<void> pump(
    WidgetTester tester,
    Future<bool> Function(BuildContext context) action, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    UserModel? user = _traveler,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final auth = _MockAuthBloc();
    when(
      () => auth.state,
    ).thenReturn(user == null ? const AuthInitial() : AuthAuthenticated(user));
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async => results.add(await action(context)),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  Future<bool> openSheet(BuildContext context) => ensureShoppingConsent(
    context,
    bidId: 'bid-1',
    isShopping: true,
    consentGiven: false,
    merchantName: 'Zara',
    expectedDeliveryDate: DateTime(2026, 12, 15),
    parcelValue: 79.9,
    parcelValueCurrency: 'EUR',
    senderName: 'Awa Traoré',
  );

  bool confirmEnabled(WidgetTester tester) =>
      tester.widget<DonyButton>(_confirm).onPressed != null;

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // Le Shopping n'est montré qu'à quelques comptes (drapeau PostHog
  // `shopping-achat-en-ligne`). Un voyageur hors de cette liste reçoit
  // pourtant l'achat d'un testeur : il doit pouvoir donner son adresse de
  // réception, que l'interrupteur du back soit allumé (prod) ou non.
  group('voyageur hors de la liste du drapeau PostHog', () {
    tearDown(resetShoppingFlagForTest);

    for (final back in [true, false]) {
      testWidgets('back ${back ? 'allumé' : 'éteint'} : la feuille s’ouvre '
          'et l’accord part', (tester) async {
        setShoppingConfig(ShoppingConfig(enabled: back));
        setShoppingAccountFlag(false);
        expect(shoppingVisible(), isFalse);

        await pump(tester, openSheet);
        expect(_title, findsOneWidget);

        await tapVisible(
          tester,
          find.byKey(const Key('shopping-consent-accept')),
        );
        await tapVisible(tester, _confirm);

        verify(() => shopping.recordConsent('bid-1', any())).called(1);
        expect(results, [true]);
        expect(_title, findsNothing);
      });
    }
  });

  group('ensureShoppingConsent', () {
    testWidgets('colis ordinaire : vrai tout de suite, aucune feuille', (
      tester,
    ) async {
      await pump(
        tester,
        (context) => ensureShoppingConsent(
          context,
          bidId: 'bid-1',
          isShopping: false,
          consentGiven: false,
        ),
      );

      expect(results, [true]);
      expect(_title, findsNothing);
      verifyNever(() => addresses.getAll());
    });

    testWidgets('accord déjà donné : vrai tout de suite, aucune feuille', (
      tester,
    ) async {
      await pump(
        tester,
        (context) => ensureShoppingConsent(
          context,
          bidId: 'bid-1',
          isShopping: true,
          consentGiven: true,
        ),
      );

      expect(results, [true]);
      expect(_title, findsNothing);
    });

    testWidgets(
      'achat en ligne sans accord : la feuille s’ouvre, fermée elle rend faux',
      (tester) async {
        await pump(tester, openSheet);

        expect(_title, findsOneWidget);
        expect(results, isEmpty);

        // Fermée par la croix de l'en-tête.
        await tester.tap(find.byTooltip('Fermer'));
        await tester.pumpAndSettle();

        expect(_title, findsNothing);
        expect(results, [false]);
        verifyNever(() => shopping.recordConsent(any(), any()));
      },
    );

    testWidgets('accord enregistré : mesuré avec la boutique connue, jamais '
        'l’adresse ni le nom', (tester) async {
      final analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      await getIt.unregister<ShoppingConsentCubit>();
      getIt.registerFactory<ShoppingConsentCubit>(
        () => ShoppingConsentCubit(shopping, analytics: analytics),
      );

      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingConsentGiven,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {'merchant': 'zara'});
    });

    testWidgets('accord enregistré : vrai, puis plus de feuille pour ce colis '
        '(le modèle encore ancien n’y change rien)', (tester) async {
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      expect(results, [true]);
      expect(_title, findsNothing);

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(results, [true, true]);
      expect(_title, findsNothing);
      verify(() => shopping.recordConsent(any(), any())).called(1);
    });

    testWidgets('déconnexion (resetShoppingConsentMemory) : l’accord retenu '
        'pour la session est oublié', (tester) async {
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);
      expect(results, [true]);

      resetShoppingConsentMemory();
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(_title, findsOneWidget);
    });

    testWidgets('force (refus 422 du back) : la feuille se rouvre même si '
        'l’accord est connu', (tester) async {
      await pump(
        tester,
        (context) => ensureShoppingConsent(
          context,
          bidId: 'bid-1',
          isShopping: false,
          consentGiven: true,
          force: true,
        ),
      );

      expect(_title, findsOneWidget);
    });

    testWidgets(
      'colis (BidModel) : lu sur parcelKind et shopping.consentGiven',
      (tester) async {
        BidModel bid({required bool shopping, bool consent = false}) =>
            BidModel(
              id: 'bid-9',
              announcementId: 'a1',
              senderId: 's1',
              senderName: 'Awa Traoré',
              weightKg: 2,
              status: 'PAYMENT_ESCROWED',
              parcelKind: shopping ? 'SHOPPING' : 'STANDARD',
              shopping: shopping
                  ? ShoppingView(
                      state: ShoppingState.awaitingConsent,
                      merchantName: 'Zara',
                      expectedDeliveryDate: DateTime(2026, 12, 15),
                      consentGiven: consent,
                    )
                  : null,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            );

        await pump(
          tester,
          (context) async =>
              await ensureBidShoppingConsent(context, bid(shopping: false)) &&
              await ensureBidShoppingConsent(
                context,
                bid(shopping: true, consent: true),
              ),
        );
        expect(results, [true]);
        expect(_title, findsNothing);

        await pump(
          tester,
          (context) => ensureBidShoppingConsent(context, bid(shopping: true)),
        );
        expect(_title, findsOneWidget);
        expect(
          find.textContaining(
            'Awa verra ces infos après votre accord',
            findRichText: true,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('discussion : la garde ne vaut que pour le voyageur', (
      tester,
    ) async {
      BidNegotiation thread(String role) => BidNegotiation(
        bidId: 'bid-7',
        announcementId: 'a1',
        status: 'NEGOTIATING',
        role: role,
        round: 1,
        maxRounds: 5,
        proposedGrossEur: 30,
        parcelKind: 'SHOPPING',
        shoppingMerchantName: 'Zara',
        counterpartyName: 'Awa T.',
      );

      await pump(
        tester,
        (context) =>
            ensureNegotiationShoppingConsent(context, thread('SENDER')),
      );
      expect(results, [true]);
      expect(_title, findsNothing);

      await pump(
        tester,
        (context) =>
            ensureNegotiationShoppingConsent(context, thread('TRAVELER')),
      );
      expect(_title, findsOneWidget);
    });

    testWidgets('consent sheet states cash on delivery : le brut de la '
        'proposition, rien pour la carte', (tester) async {
      BidNegotiation thread(BidPaymentMethod method) => BidNegotiation(
        bidId: 'bid-8',
        announcementId: 'a1',
        status: 'NEGOTIATING',
        role: 'TRAVELER',
        round: 1,
        maxRounds: 5,
        proposedGrossEur: 32.1,
        netEur: 30,
        parcelKind: 'SHOPPING',
        shoppingMerchantName: 'Zara',
        counterpartyName: 'Awa T.',
        paymentMethod: method,
      );

      await pump(
        tester,
        (context) => ensureNegotiationShoppingConsent(
          context,
          thread(BidPaymentMethod.cash),
        ),
      );
      final line = find.byKey(const Key('shopping-consent-cash-line'));
      expect(line, findsOneWidget);
      expect(
        tester.widget<Text>(line).data,
        startsWith('Payé en espèces à la livraison : 32,10'),
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      resetShoppingConsentMemory();
      await pump(
        tester,
        (context) => ensureNegotiationShoppingConsent(
          context,
          thread(BidPaymentMethod.stripe),
        ),
      );
      expect(_title, findsOneWidget);
      expect(find.byKey(const Key('shopping-consent-cash-line')), findsNothing);
    });

    testWidgets('fiche du colis en espèces à la livraison : la même ligne', (
      tester,
    ) async {
      final bid = BidModel(
        id: 'bid-9',
        announcementId: 'a1',
        senderId: 's1',
        status: 'PENDING',
        parcelKind: 'SHOPPING',
        paymentMethod: BidPaymentMethod.cash,
        totalSenderAmountEur: 32.1,
        createdAt: DateTime(2026, 12),
        updatedAt: DateTime(2026, 12),
      );
      await pump(tester, (context) => ensureBidShoppingConsent(context, bid));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('shopping-consent-cash-line')))
            .data,
        startsWith('Payé en espèces à la livraison : 32,10'),
      );
    });
  });

  group('isShoppingConsentRequired', () {
    test('seul le code shopping-reception-consent-required compte', () {
      expect(
        isShoppingConsentRequired(
          const ValidationException(
            'x',
            code: 'shopping-reception-consent-required',
          ),
        ),
        isTrue,
      );
      expect(
        isShoppingConsentRequired(
          const ValidationException('x', code: 'validation'),
        ),
        isFalse,
      );
      expect(isShoppingConsentRequired(null), isFalse);
    });
  });

  group('ReceptionConsentSheet', () {
    testWidgets('la valeur de l’accord de réception reste dans la devise du '
        'colis : jamais convertie pour le lecteur', (tester) async {
      ActiveRates.setServerRates({'XOF': 655.957});
      debugShoppingReaderCurrency = () => SupportedCurrency.xof;
      addTearDown(() {
        ActiveRates.resetForTest();
        debugShoppingReaderCurrency = null;
      });
      await pump(tester, openSheet);

      final texts = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          (t.data ?? '').replaceAll(RegExp('[\u00A0\u202F]'), ' '),
      ];
      expect(texts.where((t) => t.contains('≈')), isEmpty);
      expect(texts.where((t) => t.contains('F CFA')), isEmpty);
      expect(texts.where((t) => t.contains('79,90 €')), isNotEmpty);
    });

    testWidgets('adresse par défaut du carnet choisie, nom prérempli, '
        '« Confirmer » désactivé tant que la case n’est pas cochée', (
      tester,
    ) async {
      await pump(tester, openSheet);

      final home = tester.widget<DonyChip>(
        find.byKey(const Key('shopping-consent-address-addr-1')),
      );
      expect(home.selected, isTrue);
      expect(find.text('24 rue des Pyrénées, 75020 Paris'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(_field('shopping-consent-name'))
            .controller
            .text,
        'Moussa Koné',
      );
      expect(confirmEnabled(tester), isFalse);

      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      expect(confirmEnabled(tester), isTrue);

      // Nom effacé : de nouveau désactivé.
      await tester.enterText(_field('shopping-consent-name'), '  ');
      await tester.pumpAndSettle();
      expect(confirmEnabled(tester), isFalse);
    });

    testWidgets('adresse du carnet : pickupAddressId sans rue', (tester) async {
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-address-addr-2')),
      );
      await tester.enterText(_field('shopping-consent-name'), 'M. Koné');
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      final input =
          verify(
                () => shopping.recordConsent('bid-1', captureAny()),
              ).captured.single
              as ReceptionConsentInput;
      expect(input.pickupAddressId, 'addr-2');
      expect(input.street, isNull);
      expect(input.postalCode, isNull);
      expect(input.city, isNull);
      expect(input.country, isNull);
      expect(input.recipientName, 'M. Koné');
      expect(input.toJson()['consent'], isTrue);
      expect(results, [true]);
    });

    testWidgets('carnet vide : nouvelle adresse, rue, code postal, ville et '
        'pays FR par défaut', (tester) async {
      when(() => addresses.getAll()).thenAnswer((_) async => []);
      await pump(tester, openSheet);

      expect(
        tester
            .widget<DonyChip>(
              find.byKey(const Key('shopping-consent-new-address')),
            )
            .selected,
        isTrue,
      );
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      expect(confirmEnabled(tester), isFalse);

      await tester.enterText(
        _field('shopping-consent-street'),
        ' 3 rue Oberkampf ',
      );
      await tester.enterText(_field('shopping-consent-extra'), 'Bât. B');
      await tester.enterText(_field('shopping-consent-postal'), '75011');
      expect(confirmEnabled(tester), isFalse);
      await tester.enterText(_field('shopping-consent-city'), 'Paris');
      await tester.pumpAndSettle();
      expect(confirmEnabled(tester), isTrue);

      await tapVisible(tester, _confirm);

      final input =
          verify(
                () => shopping.recordConsent('bid-1', captureAny()),
              ).captured.single
              as ReceptionConsentInput;
      expect(input.pickupAddressId, isNull);
      expect(input.street, '3 rue Oberkampf');
      expect(input.extra, 'Bât. B');
      expect(input.postalCode, '75011');
      expect(input.city, 'Paris');
      expect(input.country, 'FR');
      expect(input.recipientName, 'Moussa Koné');
      expect(results, [true]);
    });

    group('numéro à appeler pour la livraison', () {
      final accept = find.byKey(const Key('shopping-consent-accept'));
      const incomplete =
          'Numéro incomplet. Écrivez-le avec l\'indicatif, ou laissez vide.';

      Future<ReceptionConsentInput> confirm(WidgetTester tester) async {
        await tapVisible(tester, accept);
        await tapVisible(tester, _confirm);
        return verify(
              () => shopping.recordConsent('bid-1', captureAny()),
            ).captured.single
            as ReceptionConsentInput;
      }

      testWidgets('proposé avec le numéro du compte, expliqué, envoyé', (
        tester,
      ) async {
        await pump(tester, openSheet, user: _withPhone);
        expect(find.text('Numéro à appeler pour la livraison'), findsOneWidget);
        expect(
          find.text(
            'Le livreur vous appelle ici. Mettez le numéro que vous voulez, '
            'ou laissez vide.',
          ),
          findsOneWidget,
        );
        expect(deliveryPhoneText(tester), '+33612345678');
        expect((await confirm(tester)).phone, '+33612345678');
      });

      testWidgets('un voyageur qui masque son numéro : champ vide, rien '
          'n’est envoyé', (tester) async {
        setPhoneHidden(hidden: true);
        await pump(tester, openSheet, user: _withPhone);
        expect(deliveryPhoneText(tester), isEmpty);
        expect((await confirm(tester)).phone, isNull);
      });

      testWidgets('réglage lu et pas masqué : numéro proposé', (tester) async {
        setPhoneHidden(hidden: false);
        await pump(tester, openSheet, user: _withPhone);
        expect(deliveryPhoneText(tester), '+33612345678');
      });

      testWidgets('un autre numéro, écrit comme en France : réécrit avec '
          'l’indicatif du pays de l’adresse', (tester) async {
        await pump(tester, openSheet, user: _withPhone);
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, '07 00 00 00 00');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(deliveryPhoneText(tester), '+33700000000');
        expect((await confirm(tester)).phone, '+33700000000');
      });

      testWidgets('envoyé sans avoir quitté le champ : numéro complet quand '
          'même', (tester) async {
        await pump(tester, openSheet);
        await tapVisible(tester, accept);
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, '0700000000');
        await tester.pumpAndSettle();
        await tester.tap(_confirm);
        await tester.pumpAndSettle();
        final input =
            verify(
                  () => shopping.recordConsent('bid-1', captureAny()),
                ).captured.single
                as ReceptionConsentInput;
        expect(input.phone, '+33700000000');
      });

      testWidgets('effacé : accepté, aucun numéro envoyé', (tester) async {
        await pump(tester, openSheet, user: _withPhone);
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, ' ');
        await tester.pumpAndSettle();
        expect((await confirm(tester)).phone, isNull);
      });

      testWidgets('incomplet : « Confirmer » attend ; l’erreur ne sort qu’en '
          'quittant le champ, et part dès qu’on corrige', (tester) async {
        await pump(tester, openSheet);
        await tapVisible(tester, accept);
        await tester.ensureVisible(deliveryPhoneField);
        await tester.enterText(deliveryPhoneField, '+33 6');
        await tester.pumpAndSettle();
        expect(confirmEnabled(tester), isFalse);
        expect(find.text(incomplete), findsNothing);

        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(find.text(incomplete), findsOneWidget);

        await tester.enterText(deliveryPhoneField, '+33 6 12 34 56 78');
        await tester.pumpAndSettle();
        expect(find.text(incomplete), findsNothing);
        expect(confirmEnabled(tester), isTrue);
      });

      testWidgets('refusé par le back : message du catalogue, la feuille '
          'reste', (tester) async {
        when(() => shopping.recordConsent(any(), any())).thenThrow(
          const ValidationException('phone', code: 'shopping-invalid-phone'),
        );
        await pump(tester, openSheet, user: _withPhone);
        await tapVisible(tester, accept);
        await tapVisible(tester, _confirm);
        expect(find.byKey(const Key('shopping-consent-error')), findsOneWidget);
        expect(find.text('Numéro incomplet'), findsOneWidget);
        expect(_title, findsOneWidget);
      });
    });

    testWidgets('« Nouvelle adresse » avec un carnet rempli : les champs '
        'remplacent l’adresse choisie', (tester) async {
      await pump(tester, openSheet);
      expect(find.byKey(const Key('shopping-consent-street')), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-new-address')),
      );

      expect(find.byKey(const Key('shopping-consent-street')), findsOneWidget);
      expect(find.text('24 rue des Pyrénées, 75020 Paris'), findsNothing);
    });

    testWidgets('carnet illisible : la nouvelle adresse est proposée', (
      tester,
    ) async {
      when(() => addresses.getAll()).thenThrow(const NetworkException('down'));
      await pump(tester, openSheet);

      expect(find.byKey(const Key('shopping-consent-street')), findsOneWidget);
    });

    testWidgets('409 shopping-consent-locked : message du catalogue, la '
        'feuille reste ouverte', (tester) async {
      when(() => shopping.recordConsent(any(), any())).thenThrow(
        const ConflictException('locked', code: 'shopping-consent-locked'),
      );
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      expect(_title, findsOneWidget);
      expect(
        find.text("L'accord ne peut plus être modifié à ce stade."),
        findsOneWidget,
      );
      expect(results, isEmpty);
    });

    testWidgets('sans nom connu : champ vide, « Confirmer » désactivé', (
      tester,
    ) async {
      await pump(tester, openSheet, user: null);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );

      expect(
        tester
            .widget<EditableText>(_field('shopping-consent-name'))
            .controller
            .text,
        isEmpty,
      );
      expect(confirmEnabled(tester), isFalse);
    });

    testWidgets('404 shopping-pickup-address-not-found : adresse retirée du '
        'choix, carnet relu, message du catalogue', (tester) async {
      var reads = 0;
      when(
        () => addresses.getAll(),
      ).thenAnswer((_) async => ++reads == 1 ? [_office, _home] : [_office]);
      when(() => shopping.recordConsent(any(), any())).thenThrow(
        const NotFoundException(apiCode: 'shopping-pickup-address-not-found'),
      );
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      verify(() => addresses.getAll()).called(2);
      expect(
        find.byKey(const Key('shopping-consent-address-addr-1')),
        findsNothing,
      );
      expect(
        tester
            .widget<DonyChip>(
              find.byKey(const Key('shopping-consent-address-addr-2')),
            )
            .selected,
        isTrue,
      );
      expect(
        find.text(
          'Cette adresse enregistrée est introuvable. Choisissez-en une autre '
          'ou saisissez-la de nouveau.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('404 puis relecture du carnet en échec : l’adresse retirée '
        'n’est plus choisie', (tester) async {
      var reads = 0;
      when(() => addresses.getAll()).thenAnswer((_) async {
        if (++reads == 1) return [_office, _home];
        throw const NetworkException('down');
      });
      when(() => shopping.recordConsent(any(), any())).thenThrow(
        const NotFoundException(apiCode: 'shopping-pickup-address-not-found'),
      );
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      expect(
        find.byKey(const Key('shopping-consent-address-addr-1')),
        findsNothing,
      );
      expect(find.text('24 rue des Pyrénées, 75020 Paris'), findsNothing);

      // Un nouvel envoi part avec l'adresse restante.
      clearInteractions(shopping);
      when(() => shopping.recordConsent(any(), any())).thenAnswer((_) async {});
      await tapVisible(tester, _confirm);
      final input =
          verify(
                () => shopping.recordConsent('bid-1', captureAny()),
              ).captured.single
              as ReceptionConsentInput;
      expect(input.pickupAddressId, 'addr-2');
    });

    testWidgets('422 shopping-reception-address-required : bandeau du '
        'catalogue dans la feuille', (tester) async {
      when(() => shopping.recordConsent(any(), any())).thenThrow(
        const ValidationException(
          'address',
          code: 'shopping-reception-address-required',
        ),
      );
      await pump(tester, openSheet);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tapVisible(tester, _confirm);

      expect(find.byKey(const Key('shopping-consent-error')), findsOneWidget);
      expect(
        find.text(
          "Indiquez l'adresse où le marchand livrera le colis : rue, code "
          'postal, ville et pays.',
        ),
        findsOneWidget,
      );
      expect(_title, findsOneWidget);
    });

    testWidgets('pendant l’envoi : ni la croix ni un glissement ne ferment '
        'la feuille, puis elle se ferme sur l’accord', (tester) async {
      final pending = Completer<void>();
      when(
        () => shopping.recordConsent(any(), any()),
      ).thenAnswer((_) => pending.future);
      await pump(tester, openSheet);

      expect(
        tester.widget<BottomSheet>(find.byType(BottomSheet)).enableDrag,
        isFalse,
      );
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-accept')),
      );
      await tester.tap(_confirm);
      await tester.pump();
      expect(tester.widget<DonyButton>(_confirm).isLoading, isTrue);

      // Le bouton tourne pendant l'envoi : pas de `pumpAndSettle`.
      await tester.tap(find.byTooltip('Fermer'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_title, findsOneWidget);
      expect(results, isEmpty);

      pending.complete();
      await tester.pumpAndSettle();
      expect(_title, findsNothing);
      expect(results, [true]);
    });

    testWidgets('expéditeur sans prénom : « L’expéditeur » en début de '
        'phrase, « l’expéditeur » au milieu', (tester) async {
      await pump(
        tester,
        (context) => ensureShoppingConsent(
          context,
          bidId: 'bid-1',
          isShopping: true,
          consentGiven: false,
          merchantName: 'Zara',
        ),
      );

      expect(
        find.text(
          "L'expéditeur verra ces infos après votre accord et le paiement, et "
          'les mettra sur sa commande chez Zara.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "Après votre accord, l'expéditeur passe commande chez Zara avec sa "
          'propre carte.',
        ),
        findsOneWidget,
      );
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final empty in [false, true]) {
        testWidgets('360 dp ${locale.languageCode}, '
            '${empty ? 'nouvelle adresse' : 'carnet'} : aucun débordement, '
            'bouton à sa taille', (tester) async {
          if (empty) {
            when(() => addresses.getAll()).thenAnswer((_) async => []);
          }
          await pump(
            tester,
            openSheet,
            user: _withPhone,
            locale: locale,
            size: const Size(360, 780),
          );

          expect(tester.takeException(), isNull);
          expect(tester.getSize(_confirm).height, greaterThanOrEqualTo(50));
          await tester.drag(
            find.byKey(const Key('shopping-consent-name')),
            const Offset(0, -600),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
