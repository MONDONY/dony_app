import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_list/bid_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

BidModel _makeBid({
  required String status,
  String id = 'bid-00000001',
  String senderName = 'Moussa Traoré',
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  String? contentCategory = 'Vêtements',
  String? description,
  bool travelerHasRated = false,
  String? trackingNumber,
  bool highValueParcel = false,
  double? parcelValue,
  String? parcelValueCurrency,
}) => BidModel(
  id: id,
  announcementId: 'ann-1',
  senderId: 'sender-1',
  senderName: senderName,
  weightKg: 3,
  pricePerKg: 15,
  contentCategory: contentCategory,
  description: description,
  status: status,
  paymentMethod: paymentMethod,
  travelerHasRated: travelerHasRated,
  trackingNumber: trackingNumber,
  highValueParcel: highValueParcel,
  parcelValue: parcelValue,
  parcelValueCurrency: parcelValueCurrency,
  createdAt: DateTime(2026, 5),
  updatedAt: DateTime(2026, 5),
);

/// Pump une [BidCard] dans un Scaffold (sans router — pas de tap sur la carte).
Future<void> _pumpCard(WidgetTester tester, BidCard card) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SingleChildScrollView(child: card)),
    ),
  );
  await tester.pump();
}

void main() {
  group('BidCard : « Poser une question »', () {
    BidCard card({
      VoidCallback? onAskQuestion,
      bool isProcessing = false,
      String status = 'PENDING',
    }) => BidCard(
      bid: _makeBid(status: status),
      isProcessing: isProcessing,
      onAccept: () {},
      onReject: () {},
      onAskQuestion: onAskQuestion,
    );

    testWidgets('callback fourni : bouton sous Refuser / Accepter', (
      tester,
    ) async {
      await _pumpCard(tester, card(onAskQuestion: () {}));

      final ask = find.widgetWithText(DonyButton, 'Poser une question');
      expect(ask, findsOneWidget);
      expect(
        tester.getTopLeft(ask).dy,
        greaterThan(
          tester.getBottomLeft(find.widgetWithText(DonyButton, 'Refuser')).dy,
        ),
      );
    });

    testWidgets('sans callback : aucun bouton (autres écrans inchangés)', (
      tester,
    ) async {
      await _pumpCard(tester, card());

      expect(find.text('Poser une question'), findsNothing);
      expect(find.text('Accepter'), findsOneWidget);
    });

    testWidgets('le tap appelle le callback une seule fois', (tester) async {
      var calls = 0;
      await _pumpCard(tester, card(onAskQuestion: () => calls++));

      await tester.tap(find.widgetWithText(DonyButton, 'Poser une question'));
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('désactivé pendant le traitement de la demande', (
      tester,
    ) async {
      var calls = 0;
      await _pumpCard(
        tester,
        card(onAskQuestion: () => calls++, isProcessing: true),
      );

      await tester.tap(
        find.widgetWithText(DonyButton, 'Poser une question'),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(calls, 0);
    });

    testWidgets('demande déjà acceptée : pas de bouton', (tester) async {
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(status: 'ACCEPTED'),
          isProcessing: false,
          onAskQuestion: () {},
        ),
      );

      expect(find.text('Poser une question'), findsNothing);
    });

    for (final locale in const ['fr', 'en']) {
      testWidgets('360 dp en $locale : une ligne, sans débordement', (
        tester,
      ) async {
        if (locale == 'en') enableEnglish();
        await initializeDateFormatting('fr_FR');
        tester.view.physicalSize = const Size(360 * 3, 800 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(child: card(onAskQuestion: () {})),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        final ask = find.byWidgetPredicate(
          (w) =>
              w is DonyButton &&
              (w.label == 'Poser une question' || w.label == 'Ask a question'),
        );
        expect(ask, findsOneWidget);
        expect(tester.getSize(ask).height, lessThanOrEqualTo(56));
      });
    }
  });

  testWidgets(
    'PENDING cash avec callbacks → bandeau « Paiement en espèces » + Refuser/Accepter',
    (tester) async {
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'PENDING',
            paymentMethod: BidPaymentMethod.cash,
          ),
          isProcessing: false,
          onAccept: () {},
          onReject: () {},
        ),
      );

      expect(find.textContaining('Paiement en espèces'), findsOneWidget);
      expect(find.text('Refuser'), findsOneWidget);
      expect(find.text('Accepter'), findsOneWidget);
    },
  );

  testWidgets('PAYMENT_ESCROWED avec callbacks → bandeau « Paiement reçu »', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(status: 'PAYMENT_ESCROWED'),
        isProcessing: false,
        onAccept: () {},
        onReject: () {},
      ),
    );

    expect(find.textContaining('Paiement reçu'), findsOneWidget);
    expect(find.textContaining('Paiement en espèces'), findsNothing);
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);
  });

  testWidgets(
    'ACCEPTED sans callbacks → pas de bandeau, badge « Accepté », pas d\'actions',
    (tester) async {
      await _pumpCard(
        tester,
        BidCard(bid: _makeBid(status: 'ACCEPTED'), isProcessing: false),
      );

      expect(find.text('Accepté'), findsOneWidget);
      expect(find.textContaining('Paiement reçu'), findsNothing);
      expect(find.textContaining('Paiement en espèces'), findsNothing);
      expect(find.text('Refuser'), findsNothing);
      expect(find.text('Accepter'), findsNothing);
    },
  );

  testWidgets('isProcessing: true → la carte se rend, Accepter en chargement', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(status: 'PAYMENT_ESCROWED'),
        isProcessing: true,
        onAccept: () {},
        onReject: () {},
      ),
    );

    // La carte se rend correctement.
    expect(find.byType(BidCard), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);

    // En chargement, le bouton Accepter remplace son libellé par un spinner :
    // « Accepter » n'est plus rendu, un CircularProgressIndicator l'est.
    expect(find.text('Accepter'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('tap sur la carte → context.push(/bids/:id)', (tester) async {
    await initializeDateFormatting('fr_FR');
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: BidCard(
                bid: _makeBid(status: 'ACCEPTED', id: 'bid-zzz'),
                isProcessing: false,
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/bids/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Bid detail ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
    );
    await tester.pump();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Bid detail bid-zzz'), findsOneWidget);
  });

  testWidgets(
    'plusieurs catégories → 1re catégorie + « +N », pas la chaîne complète',
    (tester) async {
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'ACCEPTED',
            contentCategory:
                'Vêtements & tissus, Documents & administratif, Alimentaire',
          ),
          isProcessing: false,
        ),
      );

      // 1re catégorie affichée seule, reste replié dans « +2 ».
      expect(find.text('Vêtements & tissus'), findsOneWidget);
      expect(find.text('+2'), findsOneWidget);
      // La chaîne jointe complète n'est jamais rendue telle quelle.
      expect(find.textContaining('Documents & administratif'), findsNothing);
    },
  );

  testWidgets(
    'en anglais : catégorie affichée traduite, jamais le français brut',
    (tester) async {
      useEnglish();
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'ACCEPTED',
            contentCategory:
                'Vêtements & tissus, Documents & administratif, Alimentaire',
          ),
          isProcessing: false,
        ),
      );

      expect(find.text('Clothing & fabrics'), findsOneWidget);
      expect(find.text('+2'), findsOneWidget);
      expect(find.textContaining('Vêtements'), findsNothing);
    },
  );

  testWidgets('ARRIVED sans callbacks → badge « Arrivé »', (tester) async {
    await _pumpCard(
      tester,
      BidCard(bid: _makeBid(status: 'ARRIVED'), isProcessing: false),
    );

    expect(find.text('Arrivé'), findsOneWidget);
  });

  // Régression staging : un bid accepté en mobile money passe en
  // AWAITING_PAYMENT (30 min pour le séquestre côté expéditeur) — avant le
  // fix, le _StatusDot n'avait pas d'entrée dédiée et retombait sur le
  // défaut, affichant la chaîne brute anglaise « AWAITING_PAYMENT » au
  // voyageur (quand le bid n'était pas déjà filtré hors de la liste).
  testWidgets(
    'AWAITING_PAYMENT (mobile money) sans callbacks → badge « Paiement en '
    'attente », jamais la chaîne brute',
    (tester) async {
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'AWAITING_PAYMENT',
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
          isProcessing: false,
        ),
      );

      expect(find.text('Paiement en attente'), findsOneWidget);
      expect(find.text('AWAITING_PAYMENT'), findsNothing);
      expect(find.text('Refuser'), findsNothing);
      expect(find.text('Accepter'), findsNothing);
    },
  );

  testWidgets(
    'sans catégorie mais description → pill description (ellipsis, pas d\'overflow)',
    (tester) async {
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'ACCEPTED',
            contentCategory: null,
            description:
                'Un très long texte de description du colis à transporter',
          ),
          isProcessing: false,
        ),
      );

      expect(
        find.textContaining('Un très long texte de description'),
        findsOneWidget,
      );
      // Aucun overflow rendu (le test échouerait sinon via l'exception Flutter).
      expect(tester.takeException(), isNull);
    },
  );

  group('traductions', () {
    testWidgets('en anglais : montant, actions, bandeau et statut traduits', (
      tester,
    ) async {
      useEnglish();
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'PENDING',
            paymentMethod: BidPaymentMethod.cash,
          ),
          isProcessing: false,
          onAccept: () {},
          onReject: () {},
        ),
      );

      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.textContaining('Cash payment'), findsOneWidget);
      expect(find.text('Refuser'), findsNothing);
    });

    testWidgets('en anglais : statut compact « Accepted »', (tester) async {
      useEnglish();
      await _pumpCard(
        tester,
        BidCard(bid: _makeBid(status: 'ACCEPTED'), isProcessing: false),
      );

      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Accepté'), findsNothing);
    });
  });

  testWidgets(
    'acceptBlockedMessage → raison affichée à la place du bandeau, Accepter '
    'désactivé, Refuser actif',
    (tester) async {
      var accepted = 0;
      var rejected = 0;
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(
            status: 'PENDING',
            paymentMethod: BidPaymentMethod.cash,
          ),
          isProcessing: false,
          onAccept: () => accepted++,
          onReject: () => rejected++,
          acceptBlockedMessage: 'Plus assez de kilos libres',
        ),
      );

      expect(find.text('Plus assez de kilos libres'), findsOneWidget);
      expect(find.textContaining('Paiement en espèces'), findsNothing);
      await tester.tap(find.text('Accepter'));
      await tester.tap(find.text('Refuser'));
      await tester.pump();
      expect(accepted, 0);
      expect(rejected, 1);
    },
  );

  testWidgets('colis livré, expéditeur pas encore noté : pastille « À noter » '
      '(FLUTTER-P2)', (tester) async {
    await _pumpCard(
      tester,
      BidCard(bid: _makeBid(status: 'COMPLETED'), isProcessing: false),
    );
    expect(find.text('À noter'), findsOneWidget);
  });

  testWidgets('colis livré déjà noté par le voyageur : pas de pastille', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(status: 'COMPLETED', travelerHasRated: true),
        isProcessing: false,
      ),
    );
    expect(find.text('À noter'), findsNothing);
  });

  // Le voyageur lit cette carte (listes « Demandes » et « À traiter ») : le
  // numéro de suivi n'y apparaît qu'à partir de la remise.
  group('numéro de suivi (lecteur voyageur)', () {
    for (final status in const [
      'PENDING',
      'PAYMENT_ESCROWED',
      'ACCEPTED',
      'REJECTED',
      'CANCELLED',
    ]) {
      testWidgets('$status : numéro masqué', (tester) async {
        await _pumpCard(
          tester,
          BidCard(
            bid: _makeBid(status: status, trackingNumber: 'DON-HIDDEN01'),
            isProcessing: false,
          ),
        );
        expect(find.textContaining('DON-HIDDEN01'), findsNothing);
      });
    }

    for (final status in const [
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
      'COMPLETED',
      'DELIVERED',
    ]) {
      testWidgets('$status : numéro affiché', (tester) async {
        await _pumpCard(
          tester,
          BidCard(
            bid: _makeBid(status: status, trackingNumber: 'DON-SHOWN001'),
            isProcessing: false,
          ),
        );
        expect(find.textContaining('DON-SHOWN001'), findsOneWidget);
      });
    }
  });

  testWidgets('bid_card_shows_high_value_badge_only_when_flag_true', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(status: 'PENDING', highValueParcel: true),
        isProcessing: false,
      ),
    );
    expect(find.text('Colis > 500 €'), findsOneWidget);

    // Montant présent mais drapeau faux : aucune pastille (pas de recalcul).
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(
          status: 'PENDING',
          parcelValue: 900,
          parcelValueCurrency: 'EUR',
        ),
        isProcessing: false,
      ),
    );
    expect(find.text('Colis > 500 €'), findsNothing);
  });

  testWidgets('badge de valeur élevée : EN, 360 dp, sans débordement', (
    tester,
  ) async {
    useEnglish();
    await _pumpCard(
      tester,
      BidCard(
        bid: _makeBid(status: 'PENDING', highValueParcel: true),
        isProcessing: false,
      ),
    );
    tester.view.physicalSize = const Size(360, 1600);
    await tester.pump();
    expect(find.text('Parcel > €500'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Un achat en ligne porte le nom du produit en guise de catégorie : bien
  // plus long que « Vêtements ». La pastille sortait de la carte.
  for (final english in [false, true]) {
    testWidgets('nom d\'article très long${english ? ' (en)' : ''} : la '
        'pastille reste dans la carte à 360 dp', (tester) async {
      if (english) useEnglish();
      const article =
          'ANORAK MATELASSÉ REMBOURRAGE 80 % DUVET 20 % PLUMES À CAPUCHE';
      await _pumpCard(
        tester,
        BidCard(
          bid: _makeBid(status: 'ACCEPTED', contentCategory: article),
          isProcessing: false,
        ),
      );
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();

      expect(tester.takeException(), isNull);
      final text = find.text(article);
      expect(tester.widget<Text>(text).overflow, TextOverflow.ellipsis);
      final pill = find
          .ancestor(of: text, matching: find.byType(Container))
          .first;
      final card = tester.getRect(find.byType(BidCard));
      expect(
        tester.getRect(pill).right,
        lessThanOrEqualTo(card.right - DonySpacing.base),
      );
      expect(
        tester.getRect(text).right,
        lessThanOrEqualTo(tester.getRect(pill).right),
      );
    });
  }
}
