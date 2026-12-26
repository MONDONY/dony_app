import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/gp_pro/data/models/gp_pro_status.dart';
import 'package:dony/features/gp_pro/data/repositories/gp_pro_repository.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_creation_keys.dart';
import 'package:dony/features/matching/bloc/trip_series_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_publisher.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/payments/data/models/mobile_money_payout_account.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/data/publishing_eligibility.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/traveler_status/data/traveler_status_repository.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/form_draft_test_doubles.dart'
    show registerTestPublishKycGateCubit;
import '../../../../../helpers/shopping_option_test_helpers.dart';
import '../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;
import 'summary_harness.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockTemplateRepository extends Mock implements TripTemplateRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockGpProRepository extends Mock implements GpProRepository {}

class _MockStatusRepository extends Mock implements TravelerStatusRepository {}

class _MockPriceGrid extends Mock implements PriceGridRepository {}

/// Enregistre [value] dans GetIt pour ce test seulement.
void _register<T extends Object>(T value) {
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
  addTearDown(() {
    if (getIt.isRegistered<T>()) getIt.unregister<T>();
  });
}

TripLegDraft _leg({double? price = 8, String currency = 'EUR'}) => TripLegDraft(
  arrivalCity: 'Abidjan',
  departureDate: DateTime(2030, 6, 22),
  departureTime: '09:00',
  deliveryAddress: kPickup,
  availableKg: 10,
  pricePerKg: price,
  currency: currency,
);

const _ready = StripeAccountReady(
  ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
);

/// Départ loin dans le futur : la date limite d'office (veille à 20:00) ne
/// dépend pas du jour où le test tourne.
TripWizardData _farData() => completeWizardData().copyWith(
  departureDate: DateTime(2030, 6, 19),
  handoverDeadline: null,
);

AnnouncementModel _announcement({
  String status = 'ACTIVE',
  TransportMode? transportMode,
}) => AnnouncementModel(
  id: 'a1',
  travelerId: 't1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2030, 6, 19),
  availableKg: 23,
  totalKg: 23,
  pricePerKg: 8,
  status: status,
  transportMode: transportMode,
  createdAt: DateTime(2030),
  updatedAt: DateTime(2030),
);

UserModel _user({String kycStatus = 'VERIFIED'}) => UserModel(
  id: 'u1',
  roles: const ['TRAVELER'],
  kycStatus: kycStatus,
  status: 'ACTIVE',
  travelerStatus: TravelerStatus.individual,
);

void main() {
  late SummaryHarness h;

  setUpAll(() async {
    SummaryHarness.registerFallbacks();
    await loadAppFonts();
    await initializeDateFormatting('fr');
  });

  setUp(() {
    DonySnackbar.clearDedup();
    h = SummaryHarness();
    // Carte « trajet récurrent » de l'écran de succès.
    if (getIt.isRegistered<TripSeriesCubit>()) {
      getIt.unregister<TripSeriesCubit>();
    }
    getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
      (a, _) => TripSeriesCubit(
        a,
        _MockAnnouncementRepository(),
        _MockTemplateRepository(),
        h.analytics,
      ),
    );
    if (!getIt.isRegistered<AnalyticsService>()) {
      getIt.registerSingleton<AnalyticsService>(h.analytics);
      addTearDown(() => getIt.unregister<AnalyticsService>());
    }
  });

  tearDown(() {
    if (getIt.isRegistered<TripSeriesCubit>()) {
      getIt.unregister<TripSeriesCubit>();
    }
  });

  testWidgets('publish sends PLANE, KG_EXACT and default deadline', (
    tester,
  ) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      authState: AuthAuthenticated(_user()),
    );
    await h.tapKey(tester, 'summary-publish');

    final sent = h.sentEvents();
    expect(sent, hasLength(1));
    final e = sent.single as AnnouncementCreateRequested;
    expect(e.transportMode, TransportMode.plane);
    expect(e.capacityUnit, 'KG_EXACT');
    expect(e.handoverDeadline, DateTime(2030, 6, 18, 20));
    expect(e.saveAsDraft, isFalse);
    expect(e.acceptedPaymentMethods, ['STRIPE', 'CASH']);
    expect(e.pricingMode, 'KG');
  });

  testWidgets('item prices kept (MIXED) when the grid could not be read', (
    tester,
  ) async {
    final repo = _MockPriceGrid();
    when(() => repo.getItems()).thenThrow(Exception('offline'));
    final grid = TripWizardGridCubit(repo);
    addTearDown(grid.close);
    await grid.load();
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData().copyWith(itemPricesOn: true),
      grid: grid,
      authState: AuthAuthenticated(_user()),
    );
    await h.tapKey(tester, 'summary-publish');
    final e = h.sentEvents().single as AnnouncementCreateRequested;
    expect(e.pricingMode, 'MIXED');
  });

  testWidgets('item prices dropped (KG) when the grid read is empty', (
    tester,
  ) async {
    final repo = _MockPriceGrid();
    when(() => repo.getItems()).thenAnswer((_) async => const []);
    final grid = TripWizardGridCubit(repo);
    addTearDown(grid.close);
    await grid.load();
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData().copyWith(itemPricesOn: true),
      grid: grid,
      authState: AuthAuthenticated(_user()),
    );
    await h.tapKey(tester, 'summary-publish');
    final e = h.sentEvents().single as AnnouncementCreateRequested;
    expect(e.pricingMode, 'KG');
  });

  testWidgets('a form filled by the AI is sent with fromAi', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData().copyWith(fromAi: true),
    );
    await h.tapKey(tester, 'summary-publish');

    final sent = h.sentEvents().cast<AnnouncementCreateRequested>().single;
    expect(sent.fromAi, isTrue);
  });

  testWidgets('save draft sends saveAsDraft', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    await h.tapKey(tester, 'summary-save-draft');

    final e = h.sentEvents().single as AnnouncementCreateRequested;
    expect(e.saveAsDraft, isTrue);
  });

  testWidgets('legs use trip create event', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.legs.restore([
      TripLegDraft(
        arrivalCity: 'Abidjan',
        departureDate: DateTime(2030, 6, 22),
        departureTime: '09:00',
        deliveryAddress: kPickup,
        availableKg: 10,
        pricePerKg: 8,
        currency: 'EUR',
      ),
    ]);
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');

    final e = h.sentEvents().single as AnnouncementTripCreateRequested;
    expect(e.legs, hasLength(1));
    expect(e.first.transportMode, TransportMode.plane);
    expect(e.first.capacityUnit, 'KG_EXACT');
  });

  testWidgets('a leg above the price ceiling is not sent', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.legs.restore([
      TripLegDraft(
        arrivalCity: 'Abidjan',
        departureDate: DateTime(2030, 6, 22),
        departureTime: '09:00',
        deliveryAddress: kPickup,
        availableKg: 10,
        pricePerKg: 100000,
        currency: 'EUR',
      ),
    ]);
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('an incomplete screen comes back before sending', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData().copyWith(delivery: null),
    );
    await h.tapKey(tester, 'summary-publish');
    expect(h.wizard.state.step, TripWizardStep.delivery);
    expect(h.wizard.state.highlighted, {TripWizardField.deliveryAddress});
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('store locked error returns to the departure address in orange', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(
      AnnouncementError(
        const ConflictException('locked', code: 'departure-store-locked'),
      ),
    );
    await h.settle(tester);

    expect(h.stores.state.departureLocked, isTrue);
    expect(h.wizard.state.step, TripWizardStep.pickup);
    expect(h.wizard.state.highlighted, {TripWizardField.pickupAddress});
  });

  testWidgets('pro limit shows upgrade dialog', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(
      AnnouncementProLimitReached(
        const ForbiddenException('limit', 'pro-limit-reached'),
      ),
    );
    await h.settle(tester);

    final l = await AppLocalizations.delegate.load(AppL10n.fr);
    expect(find.text(l.tripPublishMonthlyLimitTitle), findsOneWidget);
  });

  testWidgets('draft limit shows its dialog too', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(
      AnnouncementDraftLimitReached(
        const ForbiddenException('limit', 'draft-limit-reached'),
      ),
    );
    await h.settle(tester);

    final l = await AppLocalizations.delegate.load(AppL10n.fr);
    expect(find.text(l.tripPublishDraftLimitTitle), findsOneWidget);
  });

  testWidgets('created trip opens the success screen', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(AnnouncementCreated(_announcement()));
    await h.settle(tester);

    expect(find.byType(DonySuccessScreen), findsOneWidget);
  });

  group('« Je reçois des achats en ligne »', () {
    late ShoppingOptionFakes fakes;
    late ShoppingOptionDraftCubit option;

    setUp(() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
      fakes = registerShoppingOptionFakes();
      option = ShoppingOptionDraftCubit(fakes.shopping, fakes.analytics)
        ..changed(readyShoppingOption);
      addTearDown(option.close);
      addTearDown(resetShoppingFlagForTest);
    });

    Future<void> publish(WidgetTester tester, AnnouncementCreated state) async {
      await h.pump(
        tester,
        stripeState: _ready,
        data: _farData(),
        shoppingOption: option,
      );
      h.annStates.add(state);
      await h.settle(tester);
    }

    testWidgets('proposée au récapitulatif, et part avec le trajet avant '
        'l\'écran de succès', (tester) async {
      await h.pump(
        tester,
        stripeState: _ready,
        data: _farData(),
        shoppingOption: option,
      );
      expect(
        find.byKey(const Key('shopping-option-publish-card')),
        findsOneWidget,
      );
      h.annStates.add(
        AnnouncementCreated(_announcement(transportMode: TransportMode.plane)),
      );
      await h.settle(tester);
      verify(
        () => fakes.shopping.saveTripOption('a1', readyShoppingOption),
      ).called(1);
      expect(find.byType(DonySuccessScreen), findsOneWidget);
    });

    testWidgets('refusée : le trajet est publié, et on dit où la régler', (
      tester,
    ) async {
      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenThrow(const OfflineException());
      await publish(
        tester,
        AnnouncementCreated(_announcement(transportMode: TransportMode.plane)),
      );
      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(
        find.textContaining('mais pas l\'option « Achats en ligne »'),
        findsOneWidget,
      );
    });

    testWidgets('« Vérifiez votre trajet » rappelle l\'option allumée, hors '
        'replay ; rien éteinte ou à plusieurs étapes', (tester) async {
      final tile = find.byKey(const Key('summary-tile-shopping'));
      await h.pump(
        tester,
        stripeState: _ready,
        data: _farData(),
        shoppingOption: option,
      );
      await h.openConfirmSheet(tester);
      expect(tile, findsOneWidget);
      final line = find.descendant(
        of: tile,
        matching: find.text('Maison, 5 kg maximum'),
      );
      expect(line, findsOneWidget);
      expect(
        find.descendant(of: tile, matching: find.text('Achats en ligne')),
        findsOneWidget,
      );
      expect(
        find.ancestor(of: line, matching: find.byType(DonyReplayMask)),
        findsWidgets,
      );
      // Le crayon ramène au récapitulatif, où se trouve l'interrupteur.
      final edit = find.descendant(of: tile, matching: find.byType(IconButton));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await h.settle(tester);
      expect(tile, findsNothing);
      expect(
        find.byKey(const Key('shopping-option-publish-card')),
        findsOneWidget,
      );

      option.changed(readyShoppingOption.withEnabled(enabled: false));
      await h.openConfirmSheet(tester);
      expect(tile, findsNothing);
      await h.tapKey(tester, 'summary-save-draft');

      option.changed(readyShoppingOption);
      h.legs.restore([_leg()]);
      await h.settle(tester);
      await h.openConfirmSheet(tester);
      expect(tile, findsNothing);
    });

    testWidgets('trajet qui n\'est pas en avion : rien ne part', (
      tester,
    ) async {
      await publish(
        tester,
        AnnouncementCreated(_announcement(transportMode: TransportMode.car)),
      );
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
      expect(find.byType(DonySuccessScreen), findsOneWidget);
    });
  });

  testWidgets('a draft resumed from the kyc gate logs its publication', (
    tester,
  ) async {
    registerTestPublishKycGateCubit();
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      publisher: TripWizardPublisher(resumedFromKycGate: true),
    );
    h.annStates.add(AnnouncementCreated(_announcement()));
    await h.settle(tester);

    verify(
      () => h.analytics.logEvent(
        AnalyticsEvents.publishKycGateResumed,
        properties: {'role': 'traveler'},
      ),
    ).called(1);
  });

  testWidgets('a plain publication logs no kyc gate resumption', (
    tester,
  ) async {
    registerTestPublishKycGateCubit();
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(AnnouncementCreated(_announcement()));
    await h.settle(tester);

    verifyNever(
      () => h.analytics.logEvent(
        AnalyticsEvents.publishKycGateResumed,
        properties: any(named: 'properties'),
      ),
    );
  });

  testWidgets('a draft opens the draft saved screen', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(AnnouncementCreated(_announcement(status: 'DRAFT')));
    await h.settle(tester);

    expect(find.byKey(const Key('trip-draft-saved')), findsOneWidget);
  });

  testWidgets('trip groups unsupported shows a warning', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(AnnouncementTripUnsupported());
    await h.settle(tester);

    final l = await AppLocalizations.delegate.load(AppL10n.fr);
    expect(find.text(l.tripLegsUnsupported), findsOneWidget);
  });

  testWidgets('a refusal renews the idempotency key', (tester) async {
    var n = 0;
    final publisher = TripWizardPublisher(
      keys: TripCreationKeys(generate: () => 'key-${n++}'),
    );
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      publisher: publisher,
    );
    await h.tapKey(tester, 'summary-publish');
    h.annStates.add(
      AnnouncementError(const ValidationException('bad', code: 'x')),
    );
    await h.settle(tester);
    // Le message d'erreur est fermé avant de republier.
    await tester.tapAt(const Offset(5, 5));
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');

    final keys = h
        .sentEvents()
        .cast<AnnouncementCreateRequested>()
        .map((e) => e.idempotencyKey)
        .toList();
    expect(keys, hasLength(2));
    expect(keys.first, isNot(keys.last));
  });

  testWidgets('identity not verified opens the gate and sends nothing', (
    tester,
  ) async {
    registerTestPublishKycGateCubit();
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      authState: AuthAuthenticated(_user(kycStatus: 'PENDING')),
    );
    await h.tapKey(tester, 'summary-publish');

    verifyNever(() => h.announcements.add(any()));
    expect(find.text('Vérification en cours'), findsOneWidget);
  });

  testWidgets('identity not verified does not block a draft', (tester) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      authState: AuthAuthenticated(_user(kycStatus: 'PENDING')),
    );
    await h.tapKey(tester, 'summary-save-draft');

    final e = h.sentEvents().single as AnnouncementCreateRequested;
    expect(e.saveAsDraft, isTrue);
  });

  testWidgets('mobile money usable in XOF is sent when switched on', (
    tester,
  ) async {
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData().copyWith(
        currency: 'XOF',
        pricePerKg: 5000.0,
        mobileMoney: true,
      ),
      mobileMoneyState: const MobileMoneyAccountLoaded(
        MobileMoneyPayoutAccounts(
          accounts: [
            MobileMoneyPayoutAccount(
              id: 'a1',
              provider: 'ORANGE_CIV',
              providerLabel: 'Orange Money',
              brand: 'ORANGE',
              country: 'CI',
              currency: 'XOF',
              msisdnMasked: '+225 •• 36',
            ),
          ],
        ),
      ),
    );
    await h.tapKey(tester, 'summary-publish');
    final e = h.sentEvents().single as AnnouncementCreateRequested;
    expect(e.acceptedPaymentMethods, ['CASH', 'MOBILE_MONEY']);
    expect(e.currency, 'XOF');
  });

  testWidgets('a leg below the price floor is not sent', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.legs.restore([_leg(price: 0.01)]);
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('a leg without price in KG mode is not sent', (tester) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.legs.restore([_leg(price: null, currency: 'XOF')]);
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');
    verifyNever(() => h.announcements.add(any()));
  });

  testWidgets('legs in two currencies are confirmed before sending', (
    tester,
  ) async {
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.legs.restore([_leg(price: 5000, currency: 'XOF')]);
    await h.settle(tester);
    await h.tapKey(tester, 'summary-publish');
    verifyNever(() => h.announcements.add(any()));
    await tester.tap(find.byKey(const Key('trip-currencies-confirm')));
    await h.settle(tester);
    expect(h.sentEvents().single, isA<AnnouncementTripCreateRequested>());
  });

  testWidgets('identity verified meanwhile on the server: published', (
    tester,
  ) async {
    final repo = _MockAuthRepository();
    when(repo.getProfile).thenAnswer((_) async => _user());
    _register<AuthRepository>(repo);
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      authState: AuthAuthenticated(_user(kycStatus: 'PENDING')),
    );
    await h.tapKey(tester, 'summary-publish');
    expect(h.sentEvents().single, isA<AnnouncementCreateRequested>());
  });

  testWidgets('traveler status asked first, then published', (tester) async {
    final gp = _MockGpProRepository();
    // Demande GP Pro déjà ouverte : elle vaut réponse, rien n'est demandé.
    when(
      gp.fetchStatus,
    ).thenAnswer((_) async => const GpProStatus(state: GpProState.pending));
    _register<GpProRepository>(gp);
    await h.pump(
      tester,
      stripeState: _ready,
      data: _farData(),
      authState: const AuthAuthenticated(
        UserModel(
          id: 'u1',
          roles: ['TRAVELER'],
          kycStatus: 'VERIFIED',
          status: 'ACTIVE',
        ),
      ),
    );
    await h.tapKey(tester, 'summary-publish');
    verify(gp.fetchStatus).called(1);
    expect(h.sentEvents().single, isA<AnnouncementCreateRequested>());
  });

  testWidgets('monthly limit opens the blocked screen, then publishes again', (
    tester,
  ) async {
    final status = _MockStatusRepository();
    when(status.checkEligibility).thenAnswer(
      (_) async => (
        eligibility: const PublishingEligibility(
          allowed: false,
          reason: PublishingReason.limitReached,
          limit: 4,
          used: 4,
        ),
        failureCode: null,
      ),
    );
    _register<TravelerStatusRepository>(status);
    await h.pump(tester, stripeState: _ready, data: _farData());
    h.annStates.add(
      AnnouncementPublishingBlocked(
        const ForbiddenException('limit', 'monthly-limit-reached'),
        PublishingReason.limitReached,
      ),
    );
    await h.settle(tester);
    await tester.tap(find.byKey(const Key('blocked-done')));
    await h.settle(tester);
    expect(h.sentEvents().single, isA<AnnouncementCreateRequested>());
  });
}
