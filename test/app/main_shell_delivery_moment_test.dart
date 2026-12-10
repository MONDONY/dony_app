import 'package:dony/app/main_shell.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/video_modal/moment_test_support.dart';

/// Livraison confirmée côté expéditeur : l'invite de note du shell émet le
/// moment ; côté voyageur, l'écran de succès de la livraison l'a déjà émis.
void main() {
  PendingRatingFound found({required bool isTravelerRating}) =>
      PendingRatingFound(
        bidId: 'b1',
        otherPartyName: 'Awa',
        otherPartyId: 'u2',
        isTravelerRating: isTravelerRating,
      );

  test(
    'note de l\'expéditeur en attente : un moment « livraison confirmée »',
    () {
      final moments = useRecordingMoments();
      notifyDeliveryMomentForRatingPrompt(found(isTravelerRating: false));
      expect(moments.triggers, [VideoModalTrigger.deliveryConfirmed]);
      expect(moments.origins.single, isNull);
    },
  );

  test('note du voyageur en attente : aucun moment (pas de doublon)', () {
    final moments = useRecordingMoments();
    notifyDeliveryMomentForRatingPrompt(found(isTravelerRating: true));
    expect(moments.emitted, isEmpty);
  });

  RatingRequest request(RaterRole role) => RatingRequest(
    id: 'r1',
    raterRole: role,
    otherPartyId: 'u2',
    otherPartyName: 'Awa',
    identityVerified: true,
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime.utc(2026, 12, 12),
    parcelCount: 1,
    totalWeightKg: 4,
    lastDeliveredAt: DateTime.utc(2026, 12, 14),
    expiresAt: DateTime.utc(2026, 12, 28),
    bidIds: const ['b1'],
  );

  test('feuille de la file avec un avis d\'expéditeur : le moment part', () {
    final moments = useRecordingMoments();
    notifyDeliveryMomentForRatingQueue([
      request(RaterRole.traveler),
      request(RaterRole.sender),
    ]);
    expect(moments.triggers, [VideoModalTrigger.deliveryConfirmed]);
  });

  test('feuille de la file sans avis d\'expéditeur : aucun moment', () {
    final moments = useRecordingMoments();
    notifyDeliveryMomentForRatingQueue([request(RaterRole.traveler)]);
    expect(moments.emitted, isEmpty);
  });
}
