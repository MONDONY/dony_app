import 'dart:async';
import 'dart:io';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNegotiations extends Mock implements BidNegotiationRepository {}

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockImages extends Mock implements ShoppingImageFetcher {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _itemName = 'Robe midi satinée';
const _itemUrl = 'https://www.zara.com/fr/robe-p1.html';

ShoppingSelectionItem _item(String id, {String? imagePath}) =>
    ShoppingSelectionItem(
      localId: id,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: _itemName,
      priceAmount: 39.95,
      priceCurrency: 'EUR',
      productUrl: Uri.parse(_itemUrl),
      imageSourceUrl: null,
      localImagePath: imagePath,
      source: ShoppingItemSource.page,
      addedAt: DateTime(2026, 12, 14, 10),
    );

AnnouncementModel _trip({
  Set<BidPaymentMethod> methods = const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
  String? country,
}) => AnnouncementModel(
  id: 'trip-1',
  travelerId: 't-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  arrivalCountryCode: country,
  departureDate: DateTime(2026, 12, 30),
  availableKg: 10,
  totalKg: 20,
  pricePerKg: 8,
  status: 'ACTIVE',
  acceptedPaymentMethods: methods,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

ShoppingCartDraft _draft(List<ShoppingSelectionItem> items) =>
    ShoppingCartDraft(
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      items: items,
      createdAt: DateTime(2026, 12, 15),
    );

ShoppingProposalForm _form(
  ShoppingCartDraft draft, {
  BidPaymentMethod method = BidPaymentMethod.stripe,
  AnnouncementModel? trip,
  String? message,
}) => ShoppingProposalForm(
  draft: draft,
  trip: trip ?? _trip(),
  deliveryDate: DateTime(2026, 12, 22),
  weightKg: 2,
  proposedTotal: 18.5,
  parcelValue: 39.95,
  customsAccepted: true,
  method: method,
  recipient: _awa,
  message: message,
);

const _awa = ShoppingRecipient.person(name: 'Awa Diop', phone: '+221771234567');

BidNegotiation _negotiation() => BidNegotiation.fromJson(const {
  'bidId': 'bid-1',
  'announcementId': 'trip-1',
  'status': 'NEGOTIATING',
});

void main() {
  late _MockNegotiations negotiations;
  late _MockShopping shopping;
  late _MockAnalytics analytics;
  late List<(String, Map<String, Object?>?)> events;

  setUpAll(() {
    registerFallbackValue(BidPaymentMethod.stripe);
    registerFallbackValue(Uri());
  });

  setUp(() {
    negotiations = _MockNegotiations();
    shopping = _MockShopping();
    analytics = _MockAnalytics();
    events = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((inv) async {
      events.add((
        inv.positionalArguments.first as String,
        inv.namedArguments[#properties] as Map<String, Object?>?,
      ));
    });
    ShoppingSelectionStore.clear();
  });

  tearDown(() {
    ShoppingSelectionStore.clear();
    resetShoppingFlagForTest();
  });

  void stubPropose(Future<BidNegotiation> Function() answer) {
    when(
      () => negotiations.propose(
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: any(named: 'recipientName'),
        recipientPhone: any(named: 'recipientPhone'),
        recipientUsername: any(named: 'recipientUsername'),
        proposedTotalEur: any(named: 'proposedTotalEur'),
        paymentMethod: any(named: 'paymentMethod'),
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        shopping: any(named: 'shopping'),
        message: any(named: 'message'),
      ),
    ).thenAnswer((_) => answer());
  }

  ShoppingProposalCubit build({ShoppingImageFetcher? images}) =>
      ShoppingProposalCubit(negotiations, shopping, analytics, images: images);

  test('proposition partie : le voyageur choisi est oublié ; celui d un autre '
      'trajet, ou un refus, le garde', () async {
    ShoppingTripChoice choice(String id) => ShoppingTripChoice(
      tripId: id,
      travelerName: 'Moussa D.',
      departureDate: DateTime(2027, 1, 5),
      destination: const ShoppingDestination(city: 'Abidjan'),
    );
    addTearDown(ShoppingTripChoiceStore.clear);

    stubPropose(() async => throw Exception('coupure'));
    ShoppingTripChoiceStore.choose(choice('trip-1'));
    await build().submit(_form(_draft([_item('a')])));
    expect(ShoppingTripChoiceStore.value?.tripId, 'trip-1');

    // Envoi reçu par le back, réponse perdue : le nouvel essai est refusé, la
    // demande existe déjà sur ce trajet.
    stubPropose(() async => throw const ServerException('x', kAlreadyBidCode));
    when(() => negotiations.myNegotiations()).thenAnswer((_) async => []);
    await build().submit(_form(_draft([_item('a')])));
    expect(ShoppingTripChoiceStore.value, isNull);

    ShoppingTripChoiceStore.choose(choice('trip-1'));
    stubPropose(() async => _negotiation());
    await build().submit(_form(_draft([_item('a')])));
    expect(ShoppingTripChoiceStore.value, isNull);

    ShoppingTripChoiceStore.choose(choice('trip-2'));
    await build().submit(_form(_draft([_item('b')])));
    expect(ShoppingTripChoiceStore.value?.tripId, 'trip-2');
  });

  test('le mot du client part avec la demande, jamais dans une mesure ni un '
      'journal', () async {
    stubPropose(() async => _negotiation());
    final form = _form(_draft([_item('a')]), message: 'Petit carton');
    await build().submit(form);
    final sent = verify(
      () => negotiations.propose(
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: any(named: 'recipientName'),
        recipientPhone: any(named: 'recipientPhone'),
        recipientUsername: any(named: 'recipientUsername'),
        proposedTotalEur: any(named: 'proposedTotalEur'),
        paymentMethod: any(named: 'paymentMethod'),
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        shopping: any(named: 'shopping'),
        message: captureAny(named: 'message'),
      ),
    ).captured;
    expect(sent, ['Petit carton']);
    expect('$events', isNot(contains('Petit carton')));
    expect('$form', isNot(contains('Petit carton')));
  });

  test('proposition partie : la personne et le moyen servent à la suivante, '
      'jamais après un refus ni un écran fermé', () async {
    addTearDown(ShoppingReservationMemory.clear);
    final trip = _trip(country: 'SN');
    ShoppingProposalForm form() => _form(_draft([_item('a')]), trip: trip);

    stubPropose(() async => throw Exception('coupure'));
    await build().submit(form());
    expect(ShoppingReservationMemory.sentTo('SN'), isNull);

    // Écran quitté, peut-être par une déconnexion : rien du compte parti ne
    // doit être écrit après elle.
    final answer = Completer<BidNegotiation>();
    stubPropose(() => answer.future);
    final left = build();
    final sending = left.submit(form());
    await left.close();
    answer.complete(_negotiation());
    await sending;
    expect(ShoppingReservationMemory.sentTo('SN'), isNull);

    stubPropose(() async => _negotiation());
    await build().submit(form());
    final sent = ShoppingReservationMemory.sentTo('SN');
    expect((sent?.recipient, sent?.method), (_awa, BidPaymentMethod.stripe));
  });

  test('submit never calls checkout nor Stripe : seule la proposition part, '
      'bloc shopping SENDER', () async {
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a')])));

    expect(cubit.state, isA<ShoppingProposalSent>());
    expect((cubit.state as ShoppingProposalSent).bidId, 'bid-1');
    final captured = verify(
      () => negotiations.propose(
        announcementId: 'trip-1',
        weightKg: 2,
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Awa Diop',
        recipientPhone: '+221771234567',
        proposedTotalEur: 18.5,
        parcelValue: 39.95,
        customsRiskAcknowledged: true,
        shopping: captureAny(named: 'shopping'),
      ),
    ).captured;
    final details = captured.single as ShoppingDetails;
    final json = details.toJson();
    expect(json['purchaser'], 'SENDER');
    expect(json['merchantCode'], 'zara');
    expect(json['expectedDeliveryDate'], '2026-12-22');
    expect(
      (json['items'] as List).single,
      containsPair('merchantCode', 'zara'),
    );
    // Aucun paiement : ni checkout du fil, ni autre appel du dépôt.
    verifyNever(() => negotiations.negotiationCheckout(any()));
    verifyNoMoreInteractions(negotiations);
    verifyZeroInteractions(shopping);
    await cubit.close();
  });

  // Back antérieur (champ absent) ou interrupteur fermé : aucune espèce,
  // même si le trajet les accepte, et rien ne part si l'écran en envoyait.
  test('cash hidden when the back does not allow it', () async {
    setShoppingConfig(const ShoppingConfig(enabled: true));
    expect(ShoppingProposalCubit.methodsFor(_trip()), [
      BidPaymentMethod.stripe,
    ]);
    expect(
      ShoppingProposalCubit.methodsFor(
        _trip(methods: const {BidPaymentMethod.cash}),
      ),
      isEmpty,
    );
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(
      _form(_draft([_item('a')]), method: BidPaymentMethod.cash),
    );
    expect(cubit.state, isA<ShoppingProposalIdle>());
    verifyZeroInteractions(negotiations);
    await cubit.close();
  });

  test('cash offered last, only when the trip and the back allow it', () {
    setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));
    expect(ShoppingProposalCubit.methodsFor(_trip()), [
      BidPaymentMethod.stripe,
      BidPaymentMethod.cash,
    ]);
    expect(
      ShoppingProposalCubit.methodsFor(
        _trip(methods: const {BidPaymentMethod.cash}),
      ),
      [BidPaymentMethod.cash],
    );
    // Trajet sans espèces : l'interrupteur du back n'en ajoute pas.
    expect(
      ShoppingProposalCubit.methodsFor(
        _trip(methods: const {BidPaymentMethod.stripe}),
      ),
      [BidPaymentMethod.stripe],
    );
  });

  test('sending cash calls propose only : aucun checkout, paymentMethod '
      'cash', () async {
    setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(
      _form(_draft([_item('a')]), method: BidPaymentMethod.cash),
    );

    expect(cubit.state, isA<ShoppingProposalSent>());
    verify(
      () => negotiations.propose(
        announcementId: 'trip-1',
        weightKg: 2,
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Awa Diop',
        recipientPhone: '+221771234567',
        proposedTotalEur: 18.5,
        paymentMethod: BidPaymentMethod.cash,
        parcelValue: 39.95,
        customsRiskAcknowledged: true,
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
    verifyNever(() => negotiations.negotiationCheckout(any()));
    verifyNoMoreInteractions(negotiations);
    verifyZeroInteractions(shopping);
    await cubit.close();
  });

  test('method measured as cash', () async {
    setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(
      _form(_draft([_item('a')]), method: BidPaymentMethod.cash),
    );

    final sent = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.shoppingProposalSent,
    );
    expect(sent.$2, containsPair('method', 'cash'));
    final proposed = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.tripNegotiationProposed,
    );
    expect(proposed.$2, containsPair('payment_method', 'CASH'));
    // Aucun montant dans les mesures.
    for (final e in events) {
      expect(e.$2.toString(), isNot(contains('18.5')));
    }
    await cubit.close();
  });

  test('422 shopping-cash-not-allowed : refus lisible, rien de retiré de '
      'la sélection', () async {
    setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));
    final a = _item('a');
    ShoppingSelectionStore.add(a);
    stubPropose(
      () async => throw const ValidationException(
        'espèces refusées',
        code: kShoppingCashNotAllowedCode,
      ),
    );
    final cubit = build();
    await cubit.submit(_form(_draft([a]), method: BidPaymentMethod.cash));

    final state = cubit.state as ShoppingProposalFailed;
    expect(state.refusal, ShoppingProposalRefusal.cashNotAllowed);
    expect(events.last.$2, {'code': kShoppingCashNotAllowedCode});
    expect(ShoppingSelectionStore.byLocalId('a'), isNotNull);
    await cubit.close();
  });

  test('analytics never carry item names or urls', () async {
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a'), _item('b')])));

    final sent = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.shoppingProposalSent,
    );
    expect(sent.$2, {
      'items': 2,
      'merchants': 1,
      'method': 'card',
      'weight_by_hand': false,
      'price_offered': false,
      'bid_id': 'bid-1',
    });
    for (final e in events) {
      final text = e.$2.toString();
      expect(text, isNot(contains(_itemName)));
      expect(text, isNot(contains('zara.com')));
      expect(text, isNot(contains('Awa')));
    }
    await cubit.close();
  });

  test('success : articles retirés de la sélection', () async {
    final a = _item('a');
    final other = _item('z');
    ShoppingSelectionStore.add(a);
    ShoppingSelectionStore.add(other, asNewLine: true);
    final draft = _draft([a]);
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(_form(draft));

    expect(ShoppingSelectionStore.byLocalId('a'), isNull);
    expect(ShoppingSelectionStore.byLocalId('z'), isNotNull);
    await cubit.close();
  });

  test(
    'images téléversées par le chemin du lot 2b, échec sans blocage',
    () async {
      final dir = Directory.systemTemp.createTempSync('proposal');
      addTearDown(() => dir.deleteSync(recursive: true));
      final ok = File('${dir.path}/a.jpg')..writeAsBytesSync([1]);
      final ko = File('${dir.path}/b.jpg')..writeAsBytesSync([2]);
      when(
        () => shopping.uploadItemImage(ok.path),
      ).thenAnswer((_) async => 'bids/u1/a.jpg');
      when(
        () => shopping.uploadItemImage(ko.path),
      ).thenThrow(const NetworkException('hors ligne'));
      stubPropose(() async => _negotiation());
      final cubit = build();
      await cubit.submit(
        _form(
          _draft([
            _item('a', imagePath: ok.path),
            _item('b', imagePath: ko.path),
          ]),
        ),
      );

      final details =
          verify(
                () => negotiations.propose(
                  announcementId: any(named: 'announcementId'),
                  weightKg: any(named: 'weightKg'),
                  description: any(named: 'description'),
                  contentCategory: any(named: 'contentCategory'),
                  recipientName: any(named: 'recipientName'),
                  recipientPhone: any(named: 'recipientPhone'),
                  recipientUsername: any(named: 'recipientUsername'),
                  proposedTotalEur: any(named: 'proposedTotalEur'),
                  paymentMethod: any(named: 'paymentMethod'),
                  parcelValue: any(named: 'parcelValue'),
                  customsRiskAcknowledged: any(
                    named: 'customsRiskAcknowledged',
                  ),
                  shopping: captureAny(named: 'shopping'),
                ),
              ).captured.single
              as ShoppingDetails;
      expect(details.items.map((i) => i.imageKey), ['bids/u1/a.jpg', null]);
      expect(cubit.state, isA<ShoppingProposalSent>());
      expect(
        events.map((e) => e.$1),
        contains(AnalyticsEvents.shoppingSelectionImageFailed),
      );
      await cubit.close();
    },
  );

  test('delivery too early sends back to the trips view', () async {
    stubPropose(
      () async => throw const ValidationException(
        'trop tôt',
        code: kShoppingDeliveryTooEarlyCode,
      ),
    );
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a')])));

    final state = cubit.state as ShoppingProposalFailed;
    expect(state.refusal, ShoppingProposalRefusal.deliveryOutdated);
    expect(events.last.$1, AnalyticsEvents.shoppingProposalFailed);
    expect(events.last.$2, {'code': kShoppingDeliveryTooEarlyCode});
    // Rien n'est retiré de la sélection après un refus.
    cubit.acknowledgeError();
    expect(cubit.state, isA<ShoppingProposalIdle>());
    await cubit.close();
  });

  test('409 accord en attente : le fil existant est retrouvé', () async {
    stubPropose(
      () async => throw const ConflictException(
        'accord',
        code: kShoppingAgreementPendingCode,
      ),
    );
    when(() => negotiations.myNegotiations()).thenAnswer(
      (_) async => [
        BidNegotiationSummary.fromJson(const {
          'bidId': 'other',
          'announcementId': 'trip-2',
          'status': 'AWAITING_PAYMENT',
        }),
        BidNegotiationSummary.fromJson(const {
          'bidId': 'bid-0',
          'announcementId': 'trip-1',
          'status': 'AWAITING_PAYMENT',
        }),
      ],
    );
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a')])));

    final state = cubit.state as ShoppingProposalFailed;
    expect(state.refusal, ShoppingProposalRefusal.agreementPending);
    expect(state.existingBidId, 'bid-0');
    verifyNever(() => negotiations.negotiationCheckout(any()));
    await cubit.close();
  });

  test('403 contact-kyc-required : vérification demandée', () async {
    stubPropose(
      () async =>
          throw const ForbiddenException('kyc', kContactKycRequiredCode),
    );
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a')])));
    expect((cubit.state as ShoppingProposalFailed).kycRequired, isTrue);
    await cubit.close();
  });

  test('sans article envoyable : rien ne part', () async {
    final cubit = build();
    await cubit.submit(_form(_draft(const [])));
    expect(cubit.state, isA<ShoppingProposalIdle>());
    verifyZeroInteractions(negotiations);
    await cubit.close();
  });

  test('mesures du chemin de proposition : trip_negotiation_proposed et '
      'shopping_parcel_created, comme BidNegotiationBloc', () async {
    stubPropose(() async => _negotiation());
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a'), _item('b')])));

    final proposed = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.tripNegotiationProposed,
    );
    expect(proposed.$2, {
      'announcement_id': 'trip-1',
      'has_custom_items': false,
      'custom_item_count': 0,
      'payment_method': 'STRIPE',
      'parcel_kind': 'shopping',
    });
    final created = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.shoppingParcelCreated,
    );
    expect(created.$2, containsPair('merchant', 'zara'));
    expect(created.$2, containsPair('weight', 2.0));
    expect(created.$2, containsPair('items', 2));
    expect(created.$2, containsPair('proof', 'items'));
    await cubit.close();
  });

  test(
    'shopping-delivery-fixed, too-late et in-past : retour aux voyageurs',
    () async {
      for (final code in const [
        kShoppingDeliveryFixedCode,
        'shopping-delivery-too-late',
        'shopping-delivery-in-past',
      ]) {
        stubPropose(() async => throw ValidationException('date', code: code));
        final cubit = build();
        await cubit.submit(_form(_draft([_item('a')])));
        expect(
          (cubit.state as ShoppingProposalFailed).refusal,
          ShoppingProposalRefusal.deliveryOutdated,
          reason: code,
        );
        await cubit.close();
      }
    },
  );

  test('409 already-bid : la proposition en cours est retrouvée', () async {
    stubPropose(
      () async => throw const ConflictException('déjà', code: kAlreadyBidCode),
    );
    when(() => negotiations.myNegotiations()).thenAnswer(
      (_) async => [
        BidNegotiationSummary.fromJson(const {
          'bidId': 'bid-0',
          'announcementId': 'trip-1',
          'status': 'NEGOTIATING',
        }),
      ],
    );
    final cubit = build();
    await cubit.submit(_form(_draft([_item('a')])));

    final state = cubit.state as ShoppingProposalFailed;
    expect(state.alreadyBid, isTrue);
    expect(state.refusal, isNull);
    expect(state.existingBidId, 'bid-0');
    await cubit.close();
  });

  test('double appui pendant l\'envoi : une seule proposition', () async {
    final pending = Completer<BidNegotiation>();
    stubPropose(() => pending.future);
    final cubit = build();
    final first = cubit.submit(_form(_draft([_item('a')])));
    await cubit.submit(_form(_draft([_item('a')])));
    pending.complete(_negotiation());
    await first;
    verify(
      () => negotiations.propose(
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: any(named: 'recipientName'),
        recipientPhone: any(named: 'recipientPhone'),
        recipientUsername: any(named: 'recipientUsername'),
        proposedTotalEur: any(named: 'proposedTotalEur'),
        paymentMethod: any(named: 'paymentMethod'),
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
    await cubit.close();
  });

  test('écran fermé pendant l\'envoi : sélection et mesures '
      'suivent quand même', () async {
    final a = _item('a');
    ShoppingSelectionStore.add(a);
    final draft = _draft([a]);
    final pending = Completer<BidNegotiation>();
    stubPropose(() => pending.future);
    final cubit = build();
    final sending = cubit.submit(_form(draft));
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    pending.complete(_negotiation());
    await sending;

    expect(ShoppingSelectionStore.byLocalId('a'), isNull);
    expect(
      events.map((e) => e.$1),
      containsAll([
        AnalyticsEvents.shoppingProposalSent,
        AnalyticsEvents.shoppingParcelCreated,
        AnalyticsEvents.tripNegotiationProposed,
      ]),
    );
  });

  test('écran fermé pendant le téléversement : rien ne part', () async {
    final dir = Directory.systemTemp.createTempSync('proposal');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/a.jpg')..writeAsBytesSync([1]);
    final upload = Completer<String>();
    when(
      () => shopping.uploadItemImage(file.path),
    ).thenAnswer((_) => upload.future);
    stubPropose(() async => _negotiation());
    final cubit = build();
    final sending = cubit.submit(
      _form(_draft([_item('a', imagePath: file.path)])),
    );
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    upload.complete('bids/u1/a.jpg');
    await sending;
    verifyZeroInteractions(negotiations);
  });

  test('nouvel essai après un refus : images déjà téléversées gardées, '
      'fichier téléversé effacé après l\'envoi', () async {
    final dir = Directory.systemTemp.createTempSync('proposal');
    addTearDown(() => dir.deleteSync(recursive: true));
    final frozen = File('${dir.path}/brouillon.jpg')..writeAsBytesSync([1]);
    final current = File('${dir.path}/courante.jpg')..writeAsBytesSync([2]);
    // La sélection a reçu une nouvelle image après « Trouver un voyageur ».
    ShoppingSelectionStore.add(_item('a', imagePath: current.path));
    when(
      () => shopping.uploadItemImage(current.path),
    ).thenAnswer((_) async => 'bids/u1/a.jpg');
    var calls = 0;
    stubPropose(() async {
      if (calls++ == 0) {
        throw const NetworkException('hors ligne');
      }
      return _negotiation();
    });
    final cubit = build();
    final form = _form(_draft([_item('a', imagePath: frozen.path)]));
    await cubit.submit(form);
    expect(cubit.state, isA<ShoppingProposalFailed>());
    cubit.acknowledgeError();
    await cubit.submit(form);

    expect(cubit.state, isA<ShoppingProposalSent>());
    verify(() => shopping.uploadItemImage(current.path)).called(1);
    expect(current.existsSync(), isFalse);
    expect(frozen.existsSync(), isFalse);
    await cubit.close();
  });

  test('brouillon refait d\'un colis : images retéléchargées puis '
      'téléversées, un échec laisse l\'article sans image', () async {
    final dir = Directory.systemTemp.createTempSync('proposal');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/r0.jpg')..writeAsBytesSync([1]);
    ShoppingSelectionItem fromParcel(String id) => _item(id).copyWith(
      source: ShoppingItemSource.parcel,
      imageSourceUrl: Uri.parse('https://cdn.test/$id.jpg?sig=1'),
    );
    final images = _MockImages();
    when(
      () => images.fetch(any(), localId: 'r0'),
    ).thenAnswer((_) async => ShoppingImageFetched(file.path, 'image/jpeg', 1));
    when(() => images.fetch(any(), localId: 'r1')).thenAnswer(
      (_) async =>
          const ShoppingImageFetchFailed(ShoppingImageFailure.httpError),
    );
    when(
      () => shopping.uploadItemImage(file.path),
    ).thenAnswer((_) async => 'bids/u1/r0.jpg');
    stubPropose(() async => _negotiation());
    final cubit = build(images: images);
    await cubit.submit(_form(_draft([fromParcel('r0'), fromParcel('r1')])));

    expect(cubit.state, isA<ShoppingProposalSent>());
    final details =
        verify(
              () => negotiations.propose(
                announcementId: any(named: 'announcementId'),
                weightKg: any(named: 'weightKg'),
                description: any(named: 'description'),
                contentCategory: any(named: 'contentCategory'),
                recipientName: any(named: 'recipientName'),
                recipientPhone: any(named: 'recipientPhone'),
                proposedTotalEur: any(named: 'proposedTotalEur'),
                parcelValue: any(named: 'parcelValue'),
                customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
                shopping: captureAny(named: 'shopping'),
              ),
            ).captured.single
            as ShoppingDetails;
    expect(details.items.map((i) => i.imageKey), ['bids/u1/r0.jpg', null]);
    final failed = events.singleWhere(
      (e) => e.$1 == AnalyticsEvents.shoppingSelectionImageFailed,
    );
    expect(failed.$2, {'merchant': 'zara', 'reason': 'httpError'});
    expect(file.existsSync(), isFalse);
    await cubit.close();
  });

  test('article de la sélection sans image : rien n\'est téléchargé chez le '
      'marchand', () async {
    final images = _MockImages();
    stubPropose(() async => _negotiation());
    final cubit = build(images: images);
    await cubit.submit(
      _form(
        _draft([
          _item('a').copyWith(
            imageSourceUrl: Uri.parse('https://static.zara.net/a.jpg'),
          ),
        ]),
      ),
    );
    expect(cubit.state, isA<ShoppingProposalSent>());
    verifyZeroInteractions(images);
    await cubit.close();
  });
}
