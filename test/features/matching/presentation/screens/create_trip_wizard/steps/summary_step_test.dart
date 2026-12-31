import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/payments/data/models/mobile_money_payout_account.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;
import '../summary_harness.dart';

const _ready = StripeAccountReady(
  ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
);
const _notConfigured = StripeAccountReady(
  ConnectAccountStatus(status: 'NOT_CREATED'),
);
const _noCountry = StripeAccountReady(
  ConnectAccountStatus(status: 'NOT_CREATED', connectAvailableInCountry: false),
);

MobileMoneyAccountLoaded _mmAccount(String currency) =>
    MobileMoneyAccountLoaded(
      MobileMoneyPayoutAccounts(
        accounts: [
          MobileMoneyPayoutAccount(
            id: 'a1',
            provider: 'ORANGE_CIV',
            providerLabel: 'Orange Money',
            brand: 'ORANGE',
            country: 'CI',
            currency: currency,
            msisdnMasked: '+225 •• 36',
          ),
        ],
      ),
    );

class _MockPriceGrid extends Mock implements PriceGridRepository {}

void main() {
  late SummaryHarness h;

  setUpAll(() async {
    SummaryHarness.registerFallbacks();
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    DonySnackbar.clearDedup();
    h = SummaryHarness();
  });

  Finder inRow(String rowKey, Finder f) =>
      find.descendant(of: find.byKey(Key(rowKey)), matching: f);

  /// Texte des valeurs d'une ligne de la feuille de confirmation.
  Finder inTile(String id, Finder f) =>
      find.descendant(of: find.byKey(Key('summary-tile-$id')), matching: f);

  testWidgets('the screen shows payment and amount first, no summary tiles', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready);

    expect(find.text('Tout est bon ?'), findsOneWidget);
    // Plus de tuiles du résumé sur l'écran : elles sont dans la feuille.
    expect(find.byKey(const Key('summary-tile-route')), findsNothing);
    expect(find.text('Paris → Dakar'), findsNothing);
    expect(find.text('Gare de Lyon → Almadies'), findsNothing);
    // Moyens de paiement, puis la somme (23 kg × 8 €).
    expect(find.text('Comment voulez-vous être payé ?'), findsOneWidget);
    expect(find.byKey(const Key('summary-amount-card')), findsOneWidget);
    expect(
      find.textContaining('Si tous vos kilos partent, vous recevez'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-amount-gain'))).data,
      contains('184'),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-amount-details'))).data,
      allOf(contains('23 kg'), contains('propositions acceptées')),
    );
    double top(Key k) => tester.getTopLeft(find.byKey(k)).dy;
    expect(
      top(const Key('summary-payment-card')),
      lessThan(top(const Key('summary-amount-card'))),
    );
    expect(find.byKey(const Key('summary-currency-line')), findsOneWidget);
    expect(find.textContaining('devise du pays de départ'), findsOneWidget);
    // Barre du bas : « Précédent » et « Publier le trajet » seulement.
    expect(find.text('Précédent'), findsOneWidget);
    expect(find.text('Publier le trajet'), findsOneWidget);
    expect(find.text('Publier mon trajet'), findsNothing);
    expect(find.text('Enregistrer en brouillon'), findsNothing);
  });

  testWidgets('« Publier le trajet » opens the complete summary sheet', (
    tester,
  ) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(description: 'au métro'),
    );
    await h.openConfirmSheet(tester);

    expect(find.text('Vérifiez votre trajet'), findsOneWidget);
    expect(inTile('route', find.text('Paris → Dakar')), findsOneWidget);
    expect(inTile('route', find.text('France → Sénégal')), findsOneWidget);
    expect(
      inTile('when', find.textContaining('remise avant le')),
      findsOneWidget,
    );
    expect(
      inTile('pickup', find.text('Gare de Lyon → Almadies')),
      findsOneWidget,
    );
    expect(inTile('pickup', find.text('modalités précisées')), findsOneWidget);
    expect(inTile('kilos', find.text('23 kg')), findsOneWidget);
    expect(inTile('kilos', find.textContaining('le kilo')), findsOneWidget);
    expect(
      inTile('kilos', find.text('propositions acceptées')),
      findsOneWidget,
    );
    expect(
      inTile('itemPrices', find.text('Désactivés : seulement le prix au kilo')),
      findsOneWidget,
    );
    expect(inTile('content', find.text('non précisé')), findsOneWidget);
    expect(
      inTile('payment', find.text('Espèces, Carte bancaire (Stripe)')),
      findsOneWidget,
    );
    expect(find.text('Publier mon trajet'), findsOneWidget);
    expect(find.text('Enregistrer en brouillon'), findsOneWidget);
    // Les deux actions sont dans le pied collant, empilées.
    double top(String k) => tester.getTopLeft(find.byKey(Key(k))).dy;
    expect(top('summary-publish'), lessThan(top('summary-save-draft')));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'while publishing, « Publier le trajet » waits and opens nothing',
    (tester) async {
      await h.pump(tester, stripeState: _ready);
      h.annStates.add(AnnouncementLoading());
      await h.settle(tester);

      final open = tester.widget<DonyButton>(
        find.byKey(const Key('summary-publish-open')),
      );
      expect(open.isLoading, isTrue);
      expect(open.onPressed, isNull);
      expect(
        tester
            .widget<DonyButton>(find.byKey(const Key('summary-previous')))
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('the payment line says when no method is left', (tester) async {
    await h.pump(
      tester,
      stripeState: _notConfigured,
      data: completeWizardData().copyWith(cash: false),
    );
    await h.openConfirmSheet(tester);
    expect(
      inTile('payment', find.text('Gardez au moins un moyen de paiement')),
      findsOneWidget,
    );
  });

  testWidgets('closing the sheet without a choice changes nothing', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready);
    await h.openConfirmSheet(tester);
    await tester.tapAt(const Offset(10, 10));
    await h.settle(tester);

    expect(find.text('Vérifiez votre trajet'), findsNothing);
    expect(h.wizard.state.step, TripWizardStep.summary);
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('item prices shown only when the profile has a grid', (
    tester,
  ) async {
    final repo = _MockPriceGrid();
    when(() => repo.getItems()).thenAnswer(
      (_) async => const [
        PriceGridItemModel(
          id: 'p1',
          label: 'Téléphone',
          unitPriceNet: 30,
          unitPriceDisplay: 33,
          position: 0,
        ),
      ],
    );
    final withGrid = TripWizardGridCubit(repo);
    addTearDown(withGrid.close);
    await withGrid.load();
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(itemPricesOn: true),
      grid: withGrid,
    );
    // Sur la somme, puis sur la ligne de la feuille.
    expect(
      find.descendant(
        of: find.byKey(const Key('summary-amount-card')),
        matching: find.textContaining('prix par article inclus'),
      ),
      findsOneWidget,
    );
    await h.openConfirmSheet(tester);
    expect(
      inTile('itemPrices', find.text('prix par article inclus')),
      findsOneWidget,
    );
  });

  testWidgets('item prices hidden without a grid even when switched on', (
    tester,
  ) async {
    final repo = _MockPriceGrid();
    when(() => repo.getItems()).thenAnswer((_) async => const []);
    final empty = TripWizardGridCubit(repo);
    addTearDown(empty.close);
    await empty.load();
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(itemPricesOn: true),
      grid: empty,
    );
    expect(find.textContaining('prix par article inclus'), findsNothing);
    await h.openConfirmSheet(tester);
    expect(find.text('prix par article inclus'), findsNothing);
    expect(
      inTile('itemPrices', find.text('Désactivés : seulement le prix au kilo')),
      findsOneWidget,
    );
  });

  testWidgets('item prices shown when the grid could not be read', (
    tester,
  ) async {
    // Grille illisible : les prix par article partent quand même (`MIXED`),
    // la tuile les annonce donc.
    final repo = _MockPriceGrid();
    when(() => repo.getItems()).thenThrow(Exception('offline'));
    final unread = TripWizardGridCubit(repo);
    addTearDown(unread.close);
    await unread.load();
    expect(unread.state.loaded, isFalse);
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(itemPricesOn: true),
      grid: unread,
    );
    await h.openConfirmSheet(tester);
    expect(
      inTile('itemPrices', find.text('prix par article inclus')),
      findsOneWidget,
    );
  });

  testWidgets(
    'adding a leg turns the recurrence off and explains why next to the legs',
    (tester) async {
      await h.pump(
        tester,
        stripeState: _ready,
        data: completeWizardData().copyWith(
          recurrence: TripRecurrenceFrequency.weekly,
        ),
      );
      h.recurrence
        ..setEnabled(true)
        ..chooseFrequency(TripRecurrenceFrequency.weekly);
      await tester.pump();
      expect(
        find.byKey(const Key('trip-recurrence-multileg-hint')),
        findsNothing,
      );

      h.legs.add(
        TripLegDraft(
          arrivalCity: 'Abidjan',
          departureDate: DateTime(2030, 6, 22),
          departureTime: '09:00',
          deliveryAddress: kPickup,
          availableKg: 10,
          pricePerKg: 8,
          currency: 'EUR',
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(h.recurrence.state.enabled, isFalse);
      expect(h.wizard.state.data.recurrence, isNull);
      expect(
        find.byKey(const Key('trip-recurrence-multileg-hint')),
        findsOneWidget,
      );
    },
  );

  testWidgets('legs without any recurrence show no hint', (tester) async {
    await h.pump(tester, stripeState: _ready);
    h.legs.add(
      TripLegDraft(
        arrivalCity: 'Abidjan',
        departureDate: DateTime(2030, 6, 22),
        departureTime: '09:00',
        deliveryAddress: kPickup,
        availableKg: 10,
        pricePerKg: 8,
        currency: 'EUR',
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      find.byKey(const Key('trip-recurrence-multileg-hint')),
      findsNothing,
    );
  });

  testWidgets('each pencil closes the sheet and goes back to its step', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready);
    const targets = {
      'route': TripWizardStep.route,
      'when': TripWizardStep.when,
      'pickup': TripWizardStep.pickup,
      'kilos': TripWizardStep.kilos,
      'itemPrices': TripWizardStep.itemPrices,
      'content': TripWizardStep.content,
      'payment': TripWizardStep.summary,
    };
    for (final e in targets.entries) {
      h.wizard.goTo(TripWizardStep.summary);
      await h.settle(tester);
      await h.openConfirmSheet(tester);
      final pencil = inTile(e.key, find.byType(IconButton));
      await tester.ensureVisible(pencil);
      await tester.pump();
      await tester.tap(pencil);
      await h.settle(tester);
      expect(find.text('Vérifiez votre trajet'), findsNothing, reason: e.key);
      expect(h.wizard.state.step, e.value, reason: e.key);
    }
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('content line lists accepted and refused', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(
        accepted: const ['Vêtements'],
        refused: const ['Alimentaire'],
      ),
    );
    await h.openConfirmSheet(tester);
    expect(inTile('content', find.textContaining('accepte :')), findsOneWidget);
    expect(inTile('content', find.textContaining('refuse :')), findsOneWidget);
    expect(inTile('pickup', find.text('modalités précisées')), findsNothing);
  });

  testWidgets('cash on by default', (tester) async {
    await h.pump(tester, stripeState: _ready);
    final cash = tester.widget<Switch>(
      find.byKey(const Key('summary-cash-switch')),
    );
    expect(cash.value, isTrue);
    await h.tapKey(tester, 'summary-cash-switch');
    expect(h.wizard.state.data.cash, isFalse);
  });

  testWidgets('card on when stripe ready', (tester) async {
    await h.pump(tester, stripeState: _ready);
    final card = tester.widget<Switch>(
      find.byKey(const Key('summary-card-switch')),
    );
    expect(card.value, isTrue);
    expect(
      find.text(
        "Paiement protégé : l'argent est bloqué puis versé à la livraison.",
      ),
      findsOneWidget,
    );
    await h.tapKey(tester, 'summary-card-switch');
    expect(h.wizard.state.data.card, isFalse);
  });

  testWidgets('card shows Activer when not configured and pushes onboarding', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _notConfigured);
    expect(find.byKey(const Key('summary-card-switch')), findsNothing);
    expect(
      inRow('summary-payment-card-row', find.text('Activer')),
      findsOneWidget,
    );
    await h.tapKey(tester, 'summary-card-activate');
    expect(find.text('onboarding-intro'), findsOneWidget);
  });

  testWidgets('card shows the checking state while Stripe loads', (
    tester,
  ) async {
    await h.pump(tester, stripeState: const StripeAccountLoading());
    expect(find.byKey(const Key('summary-card-checking')), findsOneWidget);
  });

  testWidgets('card greyed with reason when country or currency ineligible', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _noCountry);
    expect(find.byKey(const Key('summary-card-switch')), findsNothing);
    expect(find.byKey(const Key('summary-card-activate')), findsNothing);
    final l = await AppLocalizations.delegate.load(AppL10n.fr);
    expect(find.text(l.tripPublishCashOnlyBannerNoConnect), findsOneWidget);

    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(currency: 'XOF'),
    );
    expect(find.byKey(const Key('summary-card-switch')), findsNothing);
    expect(
      find.text(l.tripPublishCardCurrencyUnavailableNotice('XOF')),
      findsOneWidget,
    );
  });

  testWidgets('mobile money row only for XOF and XAF', (tester) async {
    await h.pump(tester, stripeState: _ready);
    expect(find.byKey(const Key('summary-payment-mobile-money')), findsNothing);

    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(currency: 'XOF'),
      mobileMoneyState: _mmAccount('XOF'),
    );
    final mm = tester.widget<Switch>(
      find.byKey(const Key('summary-mobile-money-switch')),
    );
    expect(mm.value, isFalse);
    await h.tapKey(tester, 'summary-mobile-money-switch');
    expect(h.wizard.state.data.mobileMoney, isTrue);

    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(currency: 'XAF'),
    );
    expect(
      find.byKey(const Key('summary-payment-mobile-money')),
      findsOneWidget,
    );
  });

  group('mobile money seul', () {
    const notice = Key('mobile-money-only-notice');

    testWidgets('prévient le voyageur, et le lien active les espèces', (
      tester,
    ) async {
      await h.pump(
        tester,
        stripeState: _notConfigured,
        data: completeWizardData().copyWith(
          currency: 'XOF',
          cash: false,
          mobileMoney: true,
        ),
        mobileMoneyState: _mmAccount('XOF'),
      );
      expect(find.byKey(notice), findsOneWidget);

      await h.tapKey(tester, 'mobile-money-only-accept-cash');
      expect(h.wizard.state.data.cash, isTrue);
      expect(h.wizard.state.data.mobileMoney, isTrue);
      expect(find.byKey(notice), findsNothing);
      verify(
        () => h.analytics.logEvent(
          'trip_cash_accepted_from_notice',
          properties: {'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets('absent avec les espèces, ou sans mobile money', (
      tester,
    ) async {
      final data = completeWizardData().copyWith(currency: 'XOF');
      await h.pump(
        tester,
        stripeState: _notConfigured,
        data: data.copyWith(cash: true, mobileMoney: true),
        mobileMoneyState: _mmAccount('XOF'),
      );
      expect(find.byKey(notice), findsNothing);

      await h.pump(
        tester,
        stripeState: _notConfigured,
        data: data.copyWith(cash: false, mobileMoney: false),
        mobileMoneyState: _mmAccount('XOF'),
      );
      expect(find.byKey(notice), findsNothing);
    });

    testWidgets('absent quand le mobile money coché ne partira pas', (
      tester,
    ) async {
      await h.pump(
        tester,
        stripeState: _notConfigured,
        data: completeWizardData().copyWith(
          currency: 'XOF',
          cash: false,
          mobileMoney: true,
        ),
        mobileMoneyState: const MobileMoneyAccountLoaded(
          MobileMoneyPayoutAccounts(),
        ),
      );
      expect(find.byKey(notice), findsNothing);
    });

    testWidgets('360 dp en anglais : aucun débordement', (tester) async {
      await h.pump(
        tester,
        locale: AppL10n.en,
        stripeState: _notConfigured,
        data: completeWizardData().copyWith(
          currency: 'XOF',
          cash: false,
          mobileMoney: true,
        ),
        mobileMoneyState: _mmAccount('XOF'),
      );
      expect(find.text('Also accept cash'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('mobile money without account shows Activer', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(currency: 'XOF'),
      mobileMoneyState: const MobileMoneyAccountLoaded(
        MobileMoneyPayoutAccounts(),
      ),
    );
    await h.tapKey(tester, 'summary-mobile-money-activate');
    expect(find.text('mm-account'), findsOneWidget);
  });

  testWidgets('mobile money in another currency offers to publish in it', (
    tester,
  ) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(currency: 'XAF'),
      mobileMoneyState: _mmAccount('XOF'),
    );
    expect(find.text('Publier en XOF'), findsOneWidget);
    await h.tapKey(tester, 'summary-mobile-money-switch-currency');
    // Feuille de confirmation existante : on confirme.
    await tester.tap(find.byKey(const Key('currency-switch-confirm')));
    await h.settle(tester);
    expect(h.wizard.state.data.currency, 'XOF');
    expect(h.wizard.state.data.currencyChosen, isTrue);
  });

  testWidgets(
    "all off shows orange 'Gardez au moins un moyen de paiement' and publish stays here",
    (tester) async {
      await h.pump(
        tester,
        stripeState: _notConfigured,
        data: completeWizardData().copyWith(cash: false),
      );
      await h.tapKey(tester, 'summary-publish');
      expect(find.text('Gardez au moins un moyen de paiement'), findsOneWidget);
      expect(h.wizard.state.step, TripWizardStep.summary);
      expect(h.wizard.state.highlighted, {TripWizardField.paymentMethod});
      verifyNever(() => h.announcements.add(any()));
    },
  );

  testWidgets('currency change marks the currency chosen', (tester) async {
    await h.pump(tester, stripeState: _ready);
    await h.tapKey(tester, 'summary-currency-change');
    // Sélecteur de devise existant : on choisit le franc CFA.
    final xof = find.textContaining('XOF');
    expect(xof, findsWidgets);
    await tester.tap(xof.first);
    await h.settle(tester);
    await tester.tap(find.byKey(const Key('currency-selector-confirm')));
    await h.settle(tester);
    expect(h.wizard.state.data.currency, 'XOF');
    expect(h.wizard.state.data.currencyChosen, isTrue);
    expect(find.textContaining('devise du pays de départ'), findsNothing);
  });

  testWidgets('add a leg link opens the legs section', (tester) async {
    await h.pump(tester, stripeState: _ready);
    expect(find.text('Vous continuez vers une autre ville ?'), findsOneWidget);
    await h.tapKey(tester, 'summary-legs-add');
    expect(find.byKey(const Key('trip-legs-section')), findsOneWidget);
  });

  testWidgets('a leg already added shows the section directly', (tester) async {
    await h.pump(tester, stripeState: _ready);
    h.legs.restore([
      TripLegDraft(
        arrivalCity: 'Abidjan',
        departureDate: DateTime(2026, 12, 22),
        departureTime: '09:00',
        deliveryAddress: kPickup,
        availableKg: 10,
        pricePerKg: 8,
      ),
    ]);
    await h.settle(tester);
    expect(find.byKey(const Key('trip-legs-section')), findsOneWidget);
  });

  /// Échelle à laquelle un texte est réellement peint : 1 s'il est à sa
  /// taille normale, moins si le `FittedBox` de [DonyButton] l'a rétréci.
  double paintedScale(WidgetTester tester, Finder text) =>
      tester.getRect(text).width / tester.getSize(text).width;

  void expectOneLine(WidgetTester tester, String key, String reason) {
    final button = find.byKey(Key(key));
    final label = find.descendant(of: button, matching: find.byType(Text));
    expect(tester.getSize(button).height, 54, reason: '$reason $key');
    expect(
      paintedScale(tester, label),
      closeTo(1, 1e-6),
      reason: '$reason $key',
    );
  }

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final dark in [false, true]) {
      final reason = '${locale.languageCode} ${dark ? 'sombre' : 'clair'}';
      testWidgets('buttons fit on one line at 360 dp ($reason)', (
        tester,
      ) async {
        await h.pump(
          tester,
          stripeState: _notConfigured,
          locale: locale,
          dark: dark,
        );
        expect(tester.takeException(), isNull);
        // Barre du bas : « Précédent » et « Publier le trajet » côte à côte.
        expectOneLine(tester, 'summary-previous', reason);
        expectOneLine(tester, 'summary-publish-open', reason);
        final previous = tester.getRect(
          find.byKey(const Key('summary-previous')),
        );
        final open = tester.getRect(
          find.byKey(const Key('summary-publish-open')),
        );
        expect(previous.top, open.top, reason: reason);
        expect(previous.right, lessThan(open.left), reason: reason);

        // Feuille : les deux actions empilées, en pleine largeur.
        await h.openConfirmSheet(tester);
        expect(tester.takeException(), isNull);
        expectOneLine(tester, 'summary-publish', reason);
        expectOneLine(tester, 'summary-save-draft', reason);
      });
    }
  }
}
