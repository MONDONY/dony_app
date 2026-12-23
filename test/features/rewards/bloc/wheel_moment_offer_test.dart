import 'package:dony/features/rewards/bloc/wheel_moment_offer.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rewards_test_doubles.dart';

void main() {
  WheelsOverview overview(
    String content, {
    String moment = 'TRIP_PUBLISHED',
    Wheel normal = kReady,
    Wheel gold = kGoldLocked,
    bool allowed = true,
  }) => WheelsOverview(
    normal: normal,
    gold: gold,
    modalAllowed: allowed,
    moments: [
      WheelMoment(moment: moment, content: content, frequency: 'DAILY'),
    ],
  );
  const trip = WheelObjective(
    type: WheelObjectiveType.tripFirstParcel,
    chances: 3,
  );
  const parcel = WheelObjective(
    type: WheelObjectiveType.parcelSent,
    chances: 2,
  );

  test('roue prête : normale ou en or', () {
    final normal = wheelOfferFor(overview('NORMAL'), 'TRIP_PUBLISHED');
    expect((normal! as WheelPlayOffer).kind, WheelKind.normal);
    final gold = wheelOfferFor(
      overview('GOLD', gold: kGoldReady),
      'TRIP_PUBLISHED',
    );
    expect((gold! as WheelPlayOffer).wheel, kGoldReady);
    expect(gold, isNot(normal));
  });

  test('objectif du moment', () {
    final state = waiting(objectives: const [trip, parcel]);
    WheelObjective? of(String moment) =>
        (wheelOfferFor(
                  overview('OBJECTIVE', moment: moment, normal: state),
                  moment,
                )
                as WheelObjectiveOffer?)
            ?.objective;
    expect(of('TRIP_PUBLISHED'), trip);
    expect(of('REQUEST_PUBLISHED'), parcel);
    expect(of('SEARCH_NO_TRIP_RESULTS'), parcel);
  });

  for (final (name, state) in <(String, WheelsOverview?)>[
    ('état inconnu', null),
    ('limite atteinte', overview('NORMAL', allowed: false)),
    ('moment absent', overview('NORMAL', moment: 'APP_OPEN')),
    ('contenu inconnu', overview('AUTRE')),
    ('aucune chance', overview('NORMAL', normal: waiting())),
    ('roue en or fermée', overview('GOLD')),
    ('aucun objectif', overview('OBJECTIVE', normal: waiting())),
    (
      'plafond du mois',
      overview(
        'OBJECTIVE',
        normal: const Wheel(status: WheelStatus.monthlyCap, objectives: [trip]),
      ),
    ),
    (
      'majorité à confirmer',
      overview(
        'OBJECTIVE',
        normal: const Wheel(
          status: WheelStatus.ageRequired,
          objectives: [trip],
        ),
      ),
    ),
  ]) {
    test('$name : rien', () {
      expect(wheelOfferFor(state, 'TRIP_PUBLISHED'), isNull);
    });
  }
}
