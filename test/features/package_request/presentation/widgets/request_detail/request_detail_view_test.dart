import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/package_request_detail_state.dart';
import 'package:dony/features/package_request/data/models/linked_trip_summary.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/package_request_insights.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/compatible_traveler_card.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_detail_view.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_offer_card.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_progress_timeline.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_travelers_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

PackageRequest _req(PackageRequestStatus s, {bool negotiable = true}) =>
    PackageRequest(
      id: 'pr-1',
      senderId: 'sender-1',
      departureCity: 'Divo',
      arrivalCity: 'Annemasse',
      desiredDate: DateTime(2026, 9, 27),
      dateToleranceDays: 2,
      weightKg: 2,
      parcelSize: ParcelSize.small,
      transportMode: TransportMode.plane,
      status: s,
      createdAt: DateTime.utc(2026, 9, 17, 6, 25),
      negotiable: negotiable,
    );

NegotiationThread _t(
  NegotiationThreadStatus s, {
  String id = 'a',
  bool myTurn = false,
  String? bidId,
  PaymentMethod? paymentMethod,
  LinkedTripSummary? linkedTrip,
}) => NegotiationThread(
  id: 't-$id',
  packageRequestId: 'pr-1',
  travelerId: 'tr-$id',
  travelerTravelDate: DateTime(2026, 9, 26),
  travelerAvailableKg: 8,
  status: s,
  currentPriceEur: 25,
  roundsCount: 1,
  lastActivityAt: DateTime(2026, 9, 17),
  createdAt: DateTime(2026, 9, 17),
  messages: const [],
  travelerName: 'Awa K.',
  isMyTurn: myTurn,
  grossPriceEur: 28,
  materializedBidId: bidId,
  paymentMethod: paymentMethod,
  linkedTrip: linkedTrip,
);

AnnouncementModel _trip(String id) => AnnouncementModel(
  id: id,
  travelerId: 'trav-$id',
  departureCity: 'Divo',
  arrivalCity: 'Annemasse',
  departureDate: DateTime(2026, 9, 26),
  availableKg: 8,
  totalKg: 10,
  pricePerKg: 7,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 9),
  updatedAt: DateTime(2026, 9),
);

final _noop = RequestDetailCallbacks.noop();

Future<void> _pump(
  WidgetTester tester,
  PackageRequestDetailLoaded state, {
  RequestDetailCallbacks? cb,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: RequestDetailView(state: state, callbacks: cb ?? _noop),
      ),
    ),
  ),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('1 brouillon : bandeau pas visible + aperçu repliée', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.draft),
        threads: const [],
        compatibleTrips: [_trip('x'), _trip('y')],
      ),
    );
    expect(find.text('Brouillon'), findsOneWidget);
    expect(find.text('Pas encore visible'), findsOneWidget);
    expect(find.text('2 voyageurs la verront'), findsOneWidget);
  });

  testWidgets('2 publiée sans offre : vues + liste + Inviter', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open),
        threads: const [],
        insights: const PackageRequestInsights(
          viewCount: 14,
          invitedAnnouncementIds: {},
        ),
        invitationsSupported: true,
        compatibleTrips: [_trip('x')],
      ),
    );
    expect(find.textContaining('14 vues'), findsOneWidget);
    expect(find.byType(RequestTravelersList), findsOneWidget);
    expect(find.text('Inviter'), findsOneWidget);
    // Jauge de la carte voyageur : reflète bien le poids de LA demande (2 kg,
    // fixture `_req`), pas une valeur en dur.
    expect(find.textContaining('votre colis : 2 kg'), findsOneWidget);
    expect(find.textContaining('8 kg libres'), findsOneWidget);
  });

  testWidgets(
    '2 ter : back à jour → personnes distinctes, pas les ouvertures',
    (tester) async {
      await _pump(
        tester,
        PackageRequestDetailLoaded(
          request: _req(PackageRequestStatus.open),
          threads: const [],
          insights: const PackageRequestInsights(
            viewCount: 14,
            uniqueViewerCount: 5,
            invitedAnnouncementIds: {},
          ),
          compatibleTrips: const [],
        ),
      );
      expect(find.textContaining('vue par 5 personnes'), findsOneWidget);
      expect(find.textContaining('14 vues'), findsNothing);
    },
  );

  testWidgets(
    '2 quater : demande publiée avant le décompte par personne → ouvertures',
    (tester) async {
      await _pump(
        tester,
        PackageRequestDetailLoaded(
          request: _req(PackageRequestStatus.open),
          threads: const [],
          insights: const PackageRequestInsights(
            viewCount: 14,
            uniqueViewerCount: 0,
            invitedAnnouncementIds: {},
          ),
          compatibleTrips: const [],
        ),
      );
      expect(find.textContaining('14 vues'), findsOneWidget);
    },
  );

  testWidgets('2 quinquies : jamais ouverte → « pas encore vue »', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open),
        threads: const [],
        insights: const PackageRequestInsights(
          viewCount: 0,
          uniqueViewerCount: 0,
          invitedAnnouncementIds: {},
        ),
        compatibleTrips: const [],
      ),
    );
    expect(find.textContaining('pas encore vue'), findsOneWidget);
  });

  testWidgets(
    '2 sexies : ancien back sans personnes distinctes ni ouverture → rien',
    (tester) async {
      await _pump(
        tester,
        PackageRequestDetailLoaded(
          request: _req(PackageRequestStatus.open),
          threads: const [],
          insights: const PackageRequestInsights(
            viewCount: 0,
            invitedAnnouncementIds: {},
          ),
          compatibleTrips: const [],
        ),
      );
      expect(find.textContaining('pas encore vue'), findsNothing);
      expect(find.textContaining('vues'), findsNothing);
    },
  );

  testWidgets('2 bis : back sans invitations → pas de bouton Inviter', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open),
        threads: const [],
        compatibleTrips: [_trip('x')],
      ),
    );
    expect(find.text('Inviter'), findsNothing);
  });

  testWidgets(
    '2 ter publiée : recherche voyageurs en échec (compatibleTrips null) → état visible',
    (tester) async {
      await _pump(
        tester,
        PackageRequestDetailLoaded(
          request: _req(PackageRequestStatus.open),
          threads: const [],
        ),
      );
      expect(
        find.text('Impossible de charger les voyageurs pour le moment'),
        findsOneWidget,
      );
    },
  );

  testWidgets('3 personne sur l axe : état vide', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open),
        threads: const [],
        compatibleTrips: const [],
      ),
    );
    expect(find.byType(RequestNoTravelersEmpty), findsOneWidget);
  });

  testWidgets('4 offres reçues : à répondre en tête, voyageurs repliés', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.negotiating),
        threads: [
          _t(NegotiationThreadStatus.open, id: 'b'),
          _t(NegotiationThreadStatus.open, myTurn: true),
        ],
        compatibleTrips: [_trip('x')],
      ),
    );
    expect(find.text('2 offres'), findsOneWidget);
    final cards = tester
        .widgetList<RequestOfferCard>(find.byType(RequestOfferCard))
        .toList();
    expect(cards.first.thread.isMyTurn, isTrue);
    expect(find.byType(RequestTravelersFold), findsOneWidget);
  });

  testWidgets('5 prix ferme : Choisir + rappel + pastille + voyageurs masqués', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open, negotiable: false),
        threads: [_t(NegotiationThreadStatus.open)],
        compatibleTrips: [_trip('x'), _trip('y')],
      ),
    );
    expect(find.text('Choisir'), findsOneWidget);
    expect(
      find.text('Les autres candidats seront déclinés automatiquement.'),
      findsOneWidget,
    );
    expect(find.text('1 candidat'), findsOneWidget);
    // La liste complète (avec Inviter) ne doit jamais apparaître ici : seul le
    // pli replié résume les voyageurs sur l'axe.
    expect(find.byType(RequestTravelersList), findsNothing);
    expect(find.byType(RequestTravelersFold), findsOneWidget);
  });

  testWidgets('6 commission espèces : bandeau ambre, autres offres visibles', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.negotiating),
        threads: [
          _t(NegotiationThreadStatus.open, id: 'b'),
          _t(NegotiationThreadStatus.awaitingCommission),
        ],
      ),
    );
    expect(
      find.text('Awa K. règle ses frais de service Yadony'),
      findsOneWidget,
    );
    expect(find.byType(RequestOfferCard), findsNWidgets(2));
  });

  testWidgets(
    '7 à finaliser : une seule offre + pastille + voyageurs masqués',
    (tester) async {
      await _pump(
        tester,
        PackageRequestDetailLoaded(
          request: _req(PackageRequestStatus.negotiating),
          threads: [
            _t(NegotiationThreadStatus.open, id: 'b'),
            _t(NegotiationThreadStatus.awaitingPayment),
          ],
          compatibleTrips: [_trip('x')],
        ),
      );
      expect(find.text('Finalisez pour réserver sa place'), findsOneWidget);
      expect(find.byType(RequestOfferCard), findsOneWidget);
      expect(find.text('À finaliser'), findsOneWidget);
      // Aucune trace des voyageurs sur l'axe : une seule offre compte ici.
      expect(find.byType(RequestTravelersList), findsNothing);
      expect(find.byType(RequestTravelersFold), findsNothing);
      expect(find.byType(CompatibleTravelerCard), findsNothing);
    },
  );

  testWidgets('8 acceptée sur un trajet proche : la frise annonce la ville du '
      'trajet, là où le colis arrive', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [
          _t(
            NegotiationThreadStatus.accepted,
            bidId: 'bid-1',
            linkedTrip: const LinkedTripSummary(
              announcementId: 'x',
              departureCity: 'Divo',
              arrivalCity: 'Genève',
              availableKg: 8,
            ),
          ),
        ],
      ),
    );
    expect(find.text('Livraison à Genève'), findsOneWidget);
    expect(find.text('Livraison à Annemasse'), findsNothing);
  });

  testWidgets('8 acceptée : talon voyageur + frise', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [_t(NegotiationThreadStatus.accepted, bidId: 'bid-1')],
        materializedBid: BidModel(
          id: 'bid-1',
          announcementId: 'x',
          senderId: 'sender-1',
          weightKg: 2,
          status: 'HANDED_OVER',
          createdAt: DateTime(2026, 9),
          updatedAt: DateTime(2026, 9),
        ),
      ),
    );
    expect(find.text('Confirmée'), findsOneWidget);
    expect(
      find.byKey(const Key('request-ticket-traveler-stub')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<RequestProgressTimeline>(find.byType(RequestProgressTimeline))
          .currentStep,
      2,
    );
    expect(find.text('payé, bloqué chez Yadony'), findsOneWidget);
  });

  testWidgets('8 ter acceptée : bid annulé → bandeau au lieu de la frise', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [_t(NegotiationThreadStatus.accepted, bidId: 'bid-1')],
        materializedBid: BidModel(
          id: 'bid-1',
          announcementId: 'x',
          senderId: 'sender-1',
          weightKg: 2,
          status: 'CANCELLED',
          createdAt: DateTime(2026, 9),
          updatedAt: DateTime(2026, 9),
        ),
      ),
    );
    expect(find.byType(RequestProgressTimeline), findsNothing);
    expect(find.text('Ce trajet n\'a pas abouti'), findsOneWidget);
  });

  testWidgets('8 bis acceptée en espèces : talon « à régler en main propre »', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [
          _t(
            NegotiationThreadStatus.accepted,
            bidId: 'bid-1',
            paymentMethod: PaymentMethod.cash,
          ),
        ],
        materializedBid: BidModel(
          id: 'bid-1',
          announcementId: 'x',
          senderId: 'sender-1',
          weightKg: 2,
          status: 'HANDED_OVER',
          createdAt: DateTime(2026, 9),
          updatedAt: DateTime(2026, 9),
        ),
      ),
    );
    expect(
      find.byKey(const Key('request-ticket-traveler-stub')),
      findsOneWidget,
    );
    expect(find.text('à régler en main propre à la remise'), findsOneWidget);
    expect(find.text('payé, bloqué chez Yadony'), findsNothing);
  });

  testWidgets('9 livrée : talon, pas de frise', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [_t(NegotiationThreadStatus.accepted, bidId: 'bid-1')],
        materializedBid: BidModel(
          id: 'bid-1',
          announcementId: 'x',
          senderId: 'sender-1',
          weightKg: 2,
          status: 'COMPLETED',
          createdAt: DateTime(2026, 9),
          updatedAt: DateTime(2026, 9),
        ),
      ),
    );
    expect(find.text('Livrée'), findsOneWidget);
    expect(find.byType(RequestProgressTimeline), findsNothing);
    expect(
      find.byKey(const Key('request-ticket-traveler-stub')),
      findsOneWidget,
    );
    expect(find.text('versé au voyageur'), findsOneWidget);
  });

  testWidgets('9 bis livrée en espèces : talon « réglé en main propre »', (
    tester,
  ) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.accepted),
        threads: [
          _t(
            NegotiationThreadStatus.accepted,
            bidId: 'bid-1',
            paymentMethod: PaymentMethod.cash,
          ),
        ],
        materializedBid: BidModel(
          id: 'bid-1',
          announcementId: 'x',
          senderId: 'sender-1',
          weightKg: 2,
          status: 'COMPLETED',
          createdAt: DateTime(2026, 9),
          updatedAt: DateTime(2026, 9),
        ),
      ),
    );
    expect(
      find.byKey(const Key('request-ticket-traveler-stub')),
      findsOneWidget,
    );
    expect(find.text('réglé en main propre'), findsOneWidget);
    expect(find.text('versé au voyageur'), findsNothing);
  });

  testWidgets('10 expirée : bandeau', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.expired),
        threads: const [],
      ),
    );
    expect(find.text('Date dépassée sans accord'), findsOneWidget);
  });

  testWidgets('11 annulée : bandeau, aucune liste', (tester) async {
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.open),
        threads: const [],
        cancelledLocally: true,
        compatibleTrips: [_trip('x')],
      ),
    );
    expect(find.text('Vous avez annulé cette demande'), findsOneWidget);
    expect(find.byType(CompatibleTravelerCard), findsNothing);
  });

  testWidgets(
    'écran traduit en anglais : vues et libellé relatif « posted … ago »',
    (tester) async {
      useEnglish();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: RequestDetailView(
                state: PackageRequestDetailLoaded(
                  request: _req(PackageRequestStatus.open),
                  threads: const [],
                  insights: const PackageRequestInsights(
                    viewCount: 14,
                    invitedAnnouncementIds: {},
                  ),
                  compatibleTrips: const [],
                ),
                callbacks: _noop,
                now: DateTime.utc(2026, 9, 17, 8, 25),
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('14 views'), findsOneWidget);
      expect(find.textContaining('posted'), findsOneWidget);
      expect(find.textContaining('h ago'), findsOneWidget);
      expect(find.textContaining('vues'), findsNothing);
    },
  );

  testWidgets('tap sur une offre ouvre le fil', (tester) async {
    String? opened;
    await _pump(
      tester,
      PackageRequestDetailLoaded(
        request: _req(PackageRequestStatus.negotiating),
        threads: [_t(NegotiationThreadStatus.open)],
      ),
      cb: RequestDetailCallbacks.noop().copyWith(
        onOpenThread: (id) => opened = id,
      ),
    );
    await tester.tap(find.byType(RequestOfferCard));
    expect(opened, 't-a');
  });
}
