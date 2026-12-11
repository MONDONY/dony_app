import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/models/connect_account_status.dart';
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

  testWidgets('shows the tiles, the payment card and the currency line', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready);

    expect(find.text('Tout est bon ?'), findsOneWidget);
    expect(find.text('Paris → Dakar'), findsOneWidget);
    expect(find.text('France → Sénégal'), findsOneWidget);
    expect(find.text('Gare de Lyon → Almadies'), findsOneWidget);
    expect(find.text('23 kg'), findsOneWidget);
    expect(find.text('propositions acceptées'), findsOneWidget);
    expect(find.text('Comment voulez-vous être payé ?'), findsOneWidget);
    expect(find.byKey(const Key('summary-currency-line')), findsOneWidget);
    expect(find.textContaining('devise du pays de départ'), findsOneWidget);
    expect(find.text('Publier mon trajet'), findsOneWidget);
    expect(find.text('Enregistrer en brouillon'), findsOneWidget);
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
    expect(find.text('prix par article inclus'), findsOneWidget);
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
    expect(find.text('prix par article inclus'), findsNothing);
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
    expect(find.text('prix par article inclus'), findsOneWidget);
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

  testWidgets('each tile goes back to its step', (tester) async {
    await h.pump(tester, stripeState: _ready);
    for (final step in [
      TripWizardStep.route,
      TripWizardStep.when,
      TripWizardStep.places,
      TripWizardStep.capacity,
      TripWizardStep.content,
    ]) {
      h.wizard.goTo(TripWizardStep.summary);
      await h.settle(tester);
      final pencil = find.descendant(
        of: find.byKey(Key('summary-tile-${step.name}')),
        matching: find.byType(IconButton),
      );
      await tester.ensureVisible(pencil);
      await tester.tap(pencil);
      await h.settle(tester);
      expect(h.wizard.state.step, step);
    }
  });

  testWidgets('content tile shows not specified when skipped', (tester) async {
    await h.pump(tester, stripeState: _ready);
    expect(
      find.descendant(
        of: find.byKey(const Key('summary-tile-content')),
        matching: find.text('non précisé'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('content tile lists accepted and refused', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: completeWizardData().copyWith(
        accepted: const ['Vêtements'],
        refused: const ['Alimentaire'],
        description: 'au métro',
      ),
    );
    expect(find.textContaining('accepte :'), findsOneWidget);
    expect(find.textContaining('refuse :'), findsOneWidget);
    expect(find.text('modalités précisées'), findsOneWidget);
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

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('buttons fit on one line at 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await h.pump(tester, stripeState: _notConfigured, locale: locale);
      expect(tester.takeException(), isNull);
      final publish = tester.getSize(find.byKey(const Key('summary-publish')));
      expect(publish.height, lessThanOrEqualTo(56));
      for (final key in ['summary-save-draft', 'summary-previous']) {
        expect(
          tester.getSize(find.byKey(Key(key))).height,
          lessThanOrEqualTo(48),
        );
      }
    });
  }
}
