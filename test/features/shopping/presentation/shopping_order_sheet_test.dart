import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

final _save = find.byKey(const Key('shopping-order-save'));
final _delete = find.byKey(const Key('shopping-order-delete'));
final _more = find.byKey(const Key('shopping-order-more'));
final _amountRow = find.byKey(const Key('shopping-order-amount-row'));

const _prefilledHelp =
    'Repris de votre demande. Corrigez-le si vous avez payé un autre montant.';

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

void main() {
  late _MockShoppingRepository repository;
  late List<BidModel?> results;
  final updated = shoppingTestBid(
    shopping: shoppingTestView(orders: [shoppingTestOrder()]),
  );

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(
      const ShoppingOrderInput(orderNumber: 'x', amount: 1, currency: 'EUR'),
    );
  });

  setUp(() async {
    repository = _MockShoppingRepository();
    results = [];
    DonySnackbar.clearDedup();
    when(
      () => repository.addOrder(any(), any()),
    ).thenAnswer((_) async => updated);
    when(
      () => repository.updateOrder(any(), any(), any()),
    ).thenAnswer((_) async => updated);
    when(
      () => repository.deleteOrder(any(), any()),
    ).thenAnswer((_) async => updated);
    await getIt.reset();
    getIt.registerFactory<ShoppingOrderCubit>(
      () => ShoppingOrderCubit(repository),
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
    ShoppingOrder? editing,
    Future<String?> Function()? pickCapture,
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
                onPressed: () async => results.add(
                  await ShoppingOrderSheet.show(
                    context,
                    bid: bid ?? shoppingTestBid(),
                    editing: editing,
                    pickCapture: pickCapture,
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

  /// « Modifier » du montant repris de la demande : son champ s'ouvre.
  Future<void> editAmount(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('shopping-order-amount-edit')));
    await tester.pump();
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<DonyButton>(_save).onPressed != null;

  group('version minimale', () {
    testWidgets('« C est commandé ? » : capture, numéro et montant visibles, '
        'le reste replié, bouton prêt sans rien saisir', (tester) async {
      await open(tester);
      expect(find.text("C'est commandé ?"), findsOneWidget);
      expect(
        find.text("Nous prévenons Moussa qu'un colis Zara va arriver."),
        findsOneWidget,
      );
      expect(find.text('Ajouter une capture'), findsOneWidget);
      expect(
        find.text('La page « Merci pour votre commande » suffit'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('shopping-order-number')), findsOneWidget);
      expect(
        find.text("Facultatif, vous pourrez l'ajouter plus tard."),
        findsOneWidget,
      );
      expect(
        find.text('Plus de détails (facultatif)', findRichText: true),
        findsOneWidget,
      );
      // Le montant part avec la commande : l'acheteur le voit avant
      // d'enregistrer, et sait d'où il vient.
      expect(_amountRow, findsOneWidget);
      expect(
        find.descendant(of: _amountRow, matching: find.textContaining('79,90')),
        findsOneWidget,
      );
      expect(find.text(_prefilledHelp), findsOneWidget);
      expect(find.byKey(const Key('shopping-order-amount')), findsNothing);
      expect(find.byKey(const Key('shopping-order-tracking')), findsNothing);
      expect(find.text("Oui, c'est commandé"), findsOneWidget);
      // Le bouton est dans le pied collant, pas dans le contenu qui défile.
      expect(
        find.ancestor(of: _save, matching: find.byType(SingleChildScrollView)),
        findsNothing,
      );
      expect(enabled(tester), isTrue);
    });

    testWidgets('un seul geste : sans numéro ni capture, la commande part '
        'avec son montant, et le numéro absent n est pas envoyé', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(
                () => repository.addOrder('bid-shop-1', captureAny()),
              ).captured.single
              as ShoppingOrderInput;
      expect(sent.toJson(), {'amount': 79.9, 'currency': 'EUR'});
      expect(results, [updated]);
    });

    testWidgets('« Pas encore » ferme la feuille sans rien enregistrer', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('shopping-order-not-yet')));
      await settle(tester);
      expect(results, [null]);
      expect(find.text("C'est commandé ?"), findsNothing);
      verifyNever(() => repository.addOrder(any(), any()));
    });

    testWidgets(
      'numéro donné : envoyé avec le montant et la devise préremplis',
      (tester) async {
        await open(tester);
        await tester.enterText(_field('shopping-order-number'), 'ZR48201937');
        await tester.pump();
        expect(enabled(tester), isTrue);

        await tester.tap(_save);
        await settle(tester);

        final sent =
            verify(
                  () => repository.addOrder('bid-shop-1', captureAny()),
                ).captured.single
                as ShoppingOrderInput;
        expect(sent.orderNumber, 'ZR48201937');
        expect(sent.amount, 79.9);
        expect(sent.currency, 'EUR');
        // L'estimation de Yadony ne devient pas une date annoncée.
        expect(sent.expectedDeliveryDate, isNull);
        expect(sent.trackingUrl, isNull);
        expect(sent.captureKey, isNull);
        verifyNever(() => repository.uploadOrderCapture(any()));
        // La feuille se ferme avec la fiche rendue par le back.
        expect(results, [updated]);
        expect(find.text("C'est commandé ?"), findsNothing);
      },
    );

    testWidgets('commande enregistrée : mesurée avec la boutique, jamais le '
        'numéro', (tester) async {
      final analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      await getIt.unregister<ShoppingOrderCubit>();
      getIt.registerFactory<ShoppingOrderCubit>(
        () => ShoppingOrderCubit(repository, analytics: analytics),
      );
      await open(tester);
      await tester.enterText(_field('shopping-order-number'), 'ZR48201937');
      await tester.pump();

      await tester.tap(_save);
      await settle(tester);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingOrderRecorded,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {'merchant': 'zara'});
    });

    testWidgets('commande refusée par le back : échec mesuré avec le code', (
      tester,
    ) async {
      final analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      when(() => repository.addOrder(any(), any())).thenThrow(
        const ConflictException('locked', code: 'shopping-orders-locked'),
      );
      await getIt.unregister<ShoppingOrderCubit>();
      getIt.registerFactory<ShoppingOrderCubit>(
        () => ShoppingOrderCubit(repository, analytics: analytics),
      );
      await open(tester);
      await tester.enterText(_field('shopping-order-number'), 'ZR48201937');
      await tester.pump();

      await tester.tap(_save);
      await settle(tester);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingOrderFailed,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {
        'merchant': 'zara',
        'action': 'add',
        'error_code': 'shopping-orders-locked',
      });
    });

    testWidgets('devise du trajet quand la valeur n’en porte pas', (
      tester,
    ) async {
      await open(
        tester,
        bid: shoppingTestBid(parcelValueCurrency: null, currency: 'XOF'),
      );
      await tester.enterText(_field('shopping-order-number'), 'A1');
      await tester.pump();
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      expect(sent.currency, 'XOF');
    });

    testWidgets(
      'montant corrigé sans ouvrir les détails : c’est lui qui part',
      (tester) async {
        await open(tester);
        await editAmount(tester);
        await tester.enterText(_field('shopping-order-amount'), '64,50');
        await tester.pump();
        await tester.tap(_save);
        await settle(tester);
        final sent =
            verify(
                  () => repository.addOrder(any(), captureAny()),
                ).captured.single
                as ShoppingOrderInput;
        expect(sent.amount, 64.5);
      },
    );

    testWidgets('sans valeur connue : montant vide et exigé, sans aide', (
      tester,
    ) async {
      await open(tester, bid: shoppingTestBid(parcelValue: null));
      expect(find.byKey(const Key('shopping-order-amount')), findsOneWidget);
      expect(find.text(_prefilledHelp), findsNothing);
      expect(find.byKey(const Key('shopping-order-tracking')), findsNothing);
      await tester.enterText(_field('shopping-order-number'), 'A1');
      await tester.pump();
      expect(enabled(tester), isFalse);
      await tester.enterText(_field('shopping-order-amount'), '49,90');
      await tester.pump();
      expect(enabled(tester), isTrue);
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      expect(sent.amount, 49.9);
    });

    // Recette du 17/12 (SEL-10) : même lecture que le prix d'un article.
    testWidgets('montant « 1.299,00 » : lu 1299, sans message', (tester) async {
      await open(tester, bid: shoppingTestBid(parcelValue: null));
      await tester.enterText(_field('shopping-order-number'), 'A1');
      await tester.enterText(_field('shopping-order-amount'), '1.299,00');
      await tester.pump();
      expect(find.text('Indiquez un montant supérieur à 0.'), findsNothing);
      expect(enabled(tester), isTrue);
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      expect(sent.amount, 1299);
    });
  });

  group('plus de détails', () {
    testWidgets('dépliés : date et lien de suivi', (tester) async {
      await open(tester);
      await tester.tap(_more);
      await settle(tester);
      expect(find.byKey(const Key('shopping-order-date')), findsOneWidget);
      expect(find.byKey(const Key('shopping-order-tracking')), findsOneWidget);
      expect(find.byKey(const Key('shopping-order-capture')), findsOneWidget);
    });

    testWidgets('montant 0 ou lien http : « Enregistrer » éteint', (
      tester,
    ) async {
      await open(tester);
      await editAmount(tester);
      await tester.tap(_more);
      await settle(tester);

      await tester.enterText(_field('shopping-order-amount'), '0');
      await tester.pump();
      expect(enabled(tester), isFalse);
      await tester.enterText(_field('shopping-order-amount'), '12');
      await tester.pump();
      expect(enabled(tester), isTrue);

      await tester.enterText(
        _field('shopping-order-tracking'),
        'http://suivi.test/1',
      );
      await tester.pump();
      expect(enabled(tester), isFalse);
      expect(
        find.text('Collez un lien qui commence par https://'),
        findsOneWidget,
      );

      await tester.enterText(
        _field('shopping-order-tracking'),
        'https://suivi.test/1',
      );
      await tester.pump();
      expect(enabled(tester), isTrue);
      await tester.ensureVisible(_save);
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      expect(sent.amount, 12);
      expect(sent.trackingUrl, 'https://suivi.test/1');
    });

    testWidgets('capture jointe : téléversée puis sa clé envoyée', (
      tester,
    ) async {
      when(
        () => repository.uploadOrderCapture(any()),
      ).thenAnswer((_) async => 'bids/sender-1/capture.jpg');
      await open(tester, pickCapture: () async => '/tmp/confirmation.png');
      await tester.tap(find.byKey(const Key('shopping-order-capture')));
      await settle(tester);
      expect(find.text('confirmation.png'), findsOneWidget);

      await tester.tap(_save);
      await settle(tester);
      verify(
        () => repository.uploadOrderCapture('/tmp/confirmation.png'),
      ).called(1);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      expect(sent.captureKey, 'bids/sender-1/capture.jpg');
    });
  });

  group('date annoncée par la boutique', () {
    Finder inDateRow(String text) => find.descendant(
      of: find.byKey(const Key('shopping-order-date')),
      matching: find.text(text),
    );

    testWidgets('new order starts without a date', (tester) async {
      // Le colis porte pourtant une estimation.
      expect(shoppingTestBid().shopping!.hasExpectedDeliveryDate, isTrue);
      await open(tester);
      await tester.tap(_more);
      await settle(tester);
      expect(inDateRow('Date annoncée par la boutique'), findsOneWidget);
      expect(inDateRow('Pas encore connue'), findsOneWidget);
    });

    testWidgets('a date read in the confirmation can be picked', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(_field('shopping-order-number'), 'ZR1');
      await tester.tap(_more);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-order-date')));
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(inDateRow('Pas encore connue'), findsNothing);

      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(() => repository.addOrder(any(), captureAny())).captured.single
              as ShoppingOrderInput;
      final now = DateTime.now();
      expect(sent.expectedDeliveryDate, DateTime(now.year, now.month, now.day));
    });

    testWidgets('editing keeps the order date', (tester) async {
      await open(
        tester,
        editing: shoppingTestOrder(
          expectedDeliveryDate: DateTime(2026, 12, 18),
        ),
      );
      expect(inDateRow('ven. 18 déc.'), findsOneWidget);
      expect(inDateRow('Pas encore connue'), findsNothing);
    });

    testWidgets('a date picked by mistake can be cleared', (tester) async {
      final clear = find.byKey(const Key('shopping-order-date-clear'));
      await open(
        tester,
        editing: shoppingTestOrder(
          expectedDeliveryDate: DateTime(2026, 12, 18),
        ),
      );
      final height = tester
          .getSize(find.byKey(const Key('shopping-order-date')))
          .height;
      expect(tester.widget<IconButton>(clear).tooltip, 'Effacer la date');
      expect(tester.getSize(clear).height, greaterThanOrEqualTo(44));

      await tester.tap(clear);
      await settle(tester);
      // Ni calendrier, ni saut de la ligne.
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(inDateRow('Pas encore connue'), findsOneWidget);
      expect(clear, findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('shopping-order-date'))).height,
        height,
      );

      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(
                () => repository.updateOrder(any(), any(), captureAny()),
              ).captured.single
              as ShoppingOrderInput;
      expect(sent.expectedDeliveryDate, isNull);
    });

    testWidgets('no date: nothing to clear', (tester) async {
      await open(tester);
      await tester.tap(_more);
      await settle(tester);
      expect(find.byKey(const Key('shopping-order-date-clear')), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : date posée, croix et '
          'textes sans débordement', (tester) async {
        await open(
          tester,
          locale: locale,
          size: const Size(360, 900),
          editing: shoppingTestOrder(
            expectedDeliveryDate: DateTime(2026, 12, 18),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('shopping-order-date-clear')),
          findsOneWidget,
        );
      });

      testWidgets('360 dp ${locale.languageCode} : date vide sur une ligne', (
        tester,
      ) async {
        await open(tester, locale: locale, size: const Size(360, 900));
        await tester.tap(_more);
        await settle(tester);
        expect(tester.takeException(), isNull);
        final texts = find.descendant(
          of: find.byKey(const Key('shopping-order-date')),
          matching: find.byType(Text),
        );
        expect(texts, findsNWidgets(2));
        for (final element in texts.evaluate()) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.byWidget(element.widget),
          );
          final style = paragraph.text.style!;
          expect(
            paragraph.size.height,
            lessThan(style.fontSize! * style.height! * 1.5),
          );
        }
      });
    }
  });

  group('erreurs', () {
    testWidgets('409 commandes verrouillées : message du catalogue, feuille '
        'ouverte', (tester) async {
      when(() => repository.addOrder(any(), any())).thenThrow(
        const ConflictException('locked', code: 'shopping-orders-locked'),
      );
      await open(tester);
      await tester.enterText(_field('shopping-order-number'), 'ZR1');
      await tester.pump();
      await tester.tap(_save);
      await settle(tester);
      expect(find.byKey(const Key('shopping-order-error')), findsOneWidget);
      expect(find.text("C'est commandé ?"), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('back d avant ce lot, numéro obligatoire : dit sous le champ, '
        'plus « Facultatif »', (tester) async {
      when(() => repository.addOrder(any(), any())).thenThrow(
        const ValidationException(
          'invalide',
          code: 'validation',
          errors: {
            'orderNumber': ['required'],
          },
        ),
      );
      await open(tester);
      await tester.tap(_save);
      await settle(tester);
      expect(find.text('Saisissez le numéro de commande.'), findsOneWidget);
      expect(find.byKey(const Key('shopping-order-later')), findsNothing);
      expect(find.byKey(const Key('shopping-order-error')), findsNothing);
      expect(results, isEmpty);
    });

    testWidgets('double tap : une seule commande envoyée', (tester) async {
      final pending = Completer<BidModel>();
      when(
        () => repository.addOrder(any(), any()),
      ).thenAnswer((_) => pending.future);
      await open(tester);
      await tester.enterText(_field('shopping-order-number'), 'ZR1');
      await tester.pump();
      await tester.tap(_save);
      await tester.pump();
      await tester.tap(_save, warnIfMissed: false);
      await tester.pump();
      verify(() => repository.addOrder(any(), any())).called(1);
      pending.complete(updated);
      await settle(tester);
    });
  });

  group('modification et suppression', () {
    final order = shoppingTestOrder(
      amount: 120,
      expectedDeliveryDate: DateTime(2026, 12, 18),
      trackingUrl: 'https://suivi.test/zr',
      captureUrl: 'https://s3.test/yadony/bids/sender-1/1_c.jpg?sig=a',
    );

    testWidgets('champs préremplis, mise à jour de la commande', (
      tester,
    ) async {
      await open(tester, editing: order);
      expect(find.text('ZR48201937'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('https://suivi.test/zr'), findsOneWidget);
      await tester.enterText(_field('shopping-order-number'), 'ZR999');
      await tester.pump();
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(
                () => repository.updateOrder(
                  'bid-shop-1',
                  'order-1',
                  captureAny(),
                ),
              ).captured.single
              as ShoppingOrderInput;
      expect(sent.orderNumber, 'ZR999');
      expect(sent.amount, 120);
      expect(sent.expectedDeliveryDate, DateTime(2026, 12, 18));
      expect(sent.trackingUrl, 'https://suivi.test/zr');
      // La capture déjà jointe est gardée.
      expect(sent.captureKey, 'bids/sender-1/1_c.jpg');
      expect(results, [updated]);
    });

    testWidgets('commande sans numéro : il s ajoute à la même commande', (
      tester,
    ) async {
      await open(tester, editing: shoppingTestOrder(orderNumber: ''));
      expect(find.text('Votre commande Zara'), findsOneWidget);
      expect(enabled(tester), isTrue);
      await tester.enterText(_field('shopping-order-number'), 'ZR48201937');
      await tester.pumpAndSettle();
      // Le libellé flotte au-dessus du champ : pas rogné par l'en-tête.
      expect(
        tester.getTopLeft(find.text('Numéro de commande')).dy,
        greaterThanOrEqualTo(
          tester
              .getTopLeft(
                find
                    .ancestor(
                      of: _field('shopping-order-number'),
                      matching: find.byType(SingleChildScrollView),
                    )
                    .first,
              )
              .dy,
        ),
      );
      await tester.tap(_save);
      await settle(tester);
      final sent =
          verify(
                () => repository.updateOrder(any(), 'order-1', captureAny()),
              ).captured.single
              as ShoppingOrderInput;
      expect(sent.orderNumber, 'ZR48201937');
      verifyNever(() => repository.addOrder(any(), any()));
    });

    testWidgets('supprimer : confirmation puis suppression', (tester) async {
      await open(tester, editing: order);
      expect(_delete, findsOneWidget);
      await tester.tap(_delete);
      await settle(tester);
      expect(find.text('Supprimer cette commande ?'), findsOneWidget);
      await tester.tap(find.text('Supprimer'));
      await settle(tester);
      verify(() => repository.deleteOrder('bid-shop-1', 'order-1')).called(1);
      expect(results, [updated]);
    });

    testWidgets('nouvelle commande : pas de suppression', (tester) async {
      await open(tester);
      expect(_delete, findsNothing);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode}, « C est commandé ? » : aucun '
        'débordement, deux boutons entiers', (tester) async {
      await open(
        tester,
        bid: shoppingTestBid(
          shopping: shoppingTestView(merchantName: 'Zalando Lounge Privé'),
          travelerName: 'Mamadou-Abdoulaye Traoré',
        ),
        locale: locale,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_save).height, greaterThanOrEqualTo(50));
      expect(
        tester.getSize(find.byKey(const Key('shopping-order-not-yet'))).height,
        greaterThanOrEqualTo(44),
      );
    });
  }

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final expanded in [false, true]) {
      testWidgets('360 dp ${locale.languageCode}, '
          '${expanded ? 'détails dépliés' : 'version minimale'} : aucun '
          'débordement', (tester) async {
        await open(
          tester,
          bid: shoppingTestBid(
            shopping: shoppingTestView(merchantName: 'Zalando Lounge Privé'),
            travelerName: 'Mamadou-Abdoulaye Traoré',
          ),
          editing: shoppingTestOrder(),
          locale: locale,
          size: const Size(360, 780),
        );
        if (!expanded) {
          // Une commande existante s'ouvre dépliée : la replier.
          await tester.tap(_more);
          await settle(tester);
        }
        expect(tester.takeException(), isNull);
        expect(tester.getSize(_save).height, greaterThanOrEqualTo(50));
        expect(tester.getSize(_delete).height, greaterThanOrEqualTo(50));
      });
    }
  }
}
