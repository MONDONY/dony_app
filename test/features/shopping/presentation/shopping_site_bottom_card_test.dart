import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_site_bottom_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Colis de la liste : jamais d'adresse.
BidModel _listed(
  String id, {
  String merchantName = 'Zara',
  String travelerName = 'Moussa Koné',
}) => shoppingTestBid(
  id: id,
  travelerName: travelerName,
  shopping: shoppingTestView(
    merchantName: merchantName,
    merchantCode: merchantName.toLowerCase(),
    receptionAddress: null,
  ),
);

/// Fiche relue par `GET /bids/{id}`, avec l'adresse.
BidModel _detail(
  String id, {
  String merchantName = 'Zara',
  String travelerName = 'Moussa Koné',
  bool ordered = false,
}) => shoppingTestBid(
  id: id,
  travelerName: travelerName,
  shopping: shoppingTestView(
    merchantName: merchantName,
    merchantCode: merchantName.toLowerCase(),
    orders: ordered ? [shoppingTestOrder()] : const [],
  ),
);

final _card = find.byKey(const Key('shopping-site-card'));
final _toggle = find.byKey(const Key('shopping-site-card-toggle'));
final _order = find.byKey(const Key('shopping-site-card-ordered'));
final _header = find.byKey(const Key('shopping-site-card-header'));
final _deliveryCard = find.byKey(const Key('shopping-delivery-card'));

void main() {
  late _MockBidRepository bids;
  late _MockShoppingRepository shopping;
  late _MockAnalytics analytics;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    bids = _MockBidRepository();
    shopping = _MockShoppingRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    registerFallbackValue(
      const ShoppingOrderInput(orderNumber: 'x', amount: 1, currency: 'EUR'),
    );
    DonySnackbar.clearDedup();
    setShoppingConfig(const ShoppingConfig(enabled: true));
    await getIt.reset();
    getIt
      ..registerFactory<ContactRevealBloc>(() => ContactRevealBloc(bids))
      ..registerFactory<ShoppingOrderCubit>(() => ShoppingOrderCubit(shopping));
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  void list(List<BidModel> parcels) => when(
    () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
  ).thenAnswer((_) async => parcels);

  void detail(BidModel bid) =>
      when(() => bids.getBidById(bid.id)).thenAnswer((_) async => bid);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Monte la carte sous une page factice, comme sur l'écran du site.
  Future<ShoppingSiteCardCubit> pump(
    WidgetTester tester, {
    String? bidId,
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    bool load = true,
    bool expand = true,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = ShoppingSiteCardCubit(
      bids,
      analytics,
      hasRealSession: () => true,
    );
    addTearDown(cubit.close);
    if (load) unawaited(cubit.load(bidId: bidId));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<ShoppingSiteCardCubit>.value(
          value: cubit,
          child: const Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: Placeholder()),
                ShoppingSiteBottomCard(),
              ],
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    // Repliée par défaut : la plupart des cas lisent la carte dépliée.
    if (expand && cubit.state.collapsed && _header.evaluate().isNotEmpty) {
      await tester.tap(_header);
      await settle(tester);
    }
    return cubit;
  }

  group('état 1 : rien sous la page', () {
    testWidgets('state none renders nothing', (tester) async {
      list(const []);
      await pump(tester);

      expect(_card, findsNothing);
      expect(find.text('Avant de payer, trouvez un voyageur'), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
      expect(_order, findsNothing);
    });

    testWidgets('pendant la lecture sans colis attendu : rien non plus', (
      tester,
    ) async {
      final pending = Completer<List<BidModel>>();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) => pending.future);
      await pump(tester);
      expect(_card, findsNothing);
      pending.complete(const []);
      await settle(tester);
      expect(_card, findsNothing);
    });

    testWidgets('pendant la lecture avec un colis attendu : une attente, '
        'puis rien s il n attend plus', (tester) async {
      final pending = Completer<List<BidModel>>();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) => pending.future);
      await pump(tester, bidId: 'a');
      expect(
        find.descendant(
          of: _card,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      pending.complete(const []);
      await settle(tester);
      expect(_card, findsNothing);
    });
  });

  group('repliée par défaut', () {
    testWidgets('accepted parcel card is collapsed to one line by default', (
      tester,
    ) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester, expand: false);

      final title = find.text('Livrer chez Moussa');
      expect(title, findsOneWidget);
      expect(tester.widget<Text>(title).maxLines, 1);
      expect(_deliveryCard, findsNothing);
      expect(_order, findsNothing);
      // Une ligne de 48 dp (et la bordure du haut).
      expect(tester.getSize(_header).height, 48);
      expect(tester.getSize(_card).height, lessThanOrEqualTo(49));
    });

    testWidgets("tap on the collapsed line shows the address and J'ai passé "
        'commande', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester, expand: false);

      await tester.tap(find.text('Livrer chez Moussa'));
      await settle(tester);

      expect(_deliveryCard, findsOneWidget);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(_order, findsOneWidget);

      // Le chevron la replie.
      await tester.tap(_toggle);
      await settle(tester);
      expect(_deliveryCard, findsNothing);
    });

    testWidgets('jamais modale : la carte vit sous la page, aucune '
        'barrière', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);
      // La seule barrière est celle de la page elle-même : aucune route
      // modale ouverte par la carte.
      expect(find.byType(ModalBarrier), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        tester.getTopLeft(_card).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byType(Placeholder)).dy),
      );
    });
  });

  group('état 2 : livrer chez', () {
    testWidgets('fiche relue : titre, colis, adresse à copier, « J ai passé '
        'commande », masquée du replay', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);

      // Le titre « Livrer chez Moussa » une seule fois (celui de la carte).
      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      expect(find.text('Zara, départ le jeu. 10 janv.'), findsOneWidget);
      expect(_deliveryCard, findsOneWidget);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(_order, findsOneWidget);
      expect(find.text("J'ai passé commande"), findsOneWidget);
      verify(() => bids.getBidById('a')).called(1);
      // Toute la carte est masquée du replay.
      expect(
        find.ancestor(of: _card, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );
    });

    testWidgets('« J ai passé commande » ouvre la feuille de commande et le '
        'mesure', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);

      await tester.tap(_order);
      await settle(tester);

      expect(find.text('Votre commande Zara'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingOrderTappedFromSite,
          properties: {'merchant': 'zara', 'state': 2},
        ),
      ).called(1);
    });

    testWidgets('double appui : une seule feuille', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);

      await tester.tap(_order);
      await tester.tap(_order, warnIfMissed: false);
      await settle(tester);

      expect(find.text('Votre commande Zara'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingOrderTappedFromSite,
          properties: any(named: 'properties'),
        ),
      ).called(1);
    });

    testWidgets('commande enregistrée : la carte disparaît (état 1), sans '
        'relire la liste', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      when(
        () => shopping.addOrder(any(), any()),
      ).thenAnswer((_) async => _detail('a', ordered: true));
      await pump(tester);

      await tester.tap(_order);
      await settle(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('shopping-order-number')),
          matching: find.byType(EditableText),
        ),
        'ZR48201937',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('shopping-order-save')));
      await settle(tester);

      expect(find.text('Votre commande Zara'), findsNothing);
      expect(_card, findsNothing);
      expect(_deliveryCard, findsNothing);
      verify(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).called(1);
    });

    testWidgets('feuille fermée sans commande : la carte reste, le bouton '
        'reprend', (tester) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);

      await tester.tap(_order);
      await settle(tester);
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);

      expect(find.text('Votre commande Zara'), findsNothing);
      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      expect(tester.widget<DonyButton>(_order).onPressed, isNotNull);
    });

    testWidgets('repliée : « Livrer chez Moussa » reste lisible', (
      tester,
    ) async {
      list([_listed('a')]);
      detail(_detail('a'));
      await pump(tester);

      await tester.tap(_toggle);
      await settle(tester);

      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      expect(_deliveryCard, findsNothing);
      expect(_order, findsNothing);
    });
  });

  group('état 3 : choisir le colis', () {
    testWidgets('boutique, voyageur et date de chaque colis, aucune adresse '
        'avant le choix', (tester) async {
      list([
        _listed('a'),
        _listed('b', merchantName: 'Amazon', travelerName: 'Awa Sow'),
      ]);
      await pump(tester);

      expect(find.text('Quel colis commandez-vous ?'), findsOneWidget);
      expect(find.text('Zara'), findsOneWidget);
      expect(find.text('Amazon'), findsOneWidget);
      expect(find.text('Avec Moussa, départ le jeu. 10 janv.'), findsOneWidget);
      expect(find.text('Avec Awa, départ le jeu. 10 janv.'), findsOneWidget);
      expect(_deliveryCard, findsNothing);
      expect(_order, findsNothing);
      verifyNever(() => bids.getBidById(any()));
    });

    testWidgets('choisir un colis : sa fiche relue, son adresse, puis '
        '« J ai passé commande »', (tester) async {
      list([
        _listed('a'),
        _listed('b', merchantName: 'Amazon', travelerName: 'Awa Sow'),
      ]);
      detail(_detail('b', merchantName: 'Amazon', travelerName: 'Awa Sow'));
      final semantics = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(find.byKey(const Key('shopping-site-card-parcel-b')));
      await settle(tester);

      verify(() => bids.getBidById('b')).called(1);
      expect(_deliveryCard, findsOneWidget);
      expect(find.text('Livrer chez Awa'), findsOneWidget);
      expect(_order, findsOneWidget);
      expect(
        tester.getSemantics(
          find.byKey(const Key('shopping-site-card-parcel-b')),
        ),
        isSemantics(isSelected: true),
      );
      semantics.dispose();
    });

    testWidgets('bidId d argument : le colis est déjà choisi', (tester) async {
      list([
        _listed('a'),
        _listed('b', merchantName: 'Amazon', travelerName: 'Awa Sow'),
      ]);
      detail(_detail('b', merchantName: 'Amazon', travelerName: 'Awa Sow'));
      await pump(tester, bidId: 'b');

      expect(find.text('Livrer chez Awa'), findsOneWidget);
      verifyNever(() => bids.getBidById('a'));
    });
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(
        '${locale.languageCode} : deux états dépliés sans débordement, '
        'boutons à leur taille',
        (tester) async {
          const small = Size(360, 640);
          list([_listed('a')]);
          detail(_detail('a'));
          await pump(tester, locale: locale, size: small);
          expect(tester.takeException(), isNull);
          expect(_order, findsOneWidget);
          expectDonyButtonLabelsFit(tester, _card);

          list([
            _listed('a', merchantName: 'Une boutique au nom très long'),
            _listed('b', travelerName: 'Maximilienne-Françoise Diop'),
          ]);
          detail(_detail('b', travelerName: 'Maximilienne-Françoise Diop'));
          await pump(tester, locale: locale, size: small, bidId: 'b');
          expect(tester.takeException(), isNull);
          expectDonyButtonLabelsFit(tester, _card);
        },
      );
    }
  });
}
