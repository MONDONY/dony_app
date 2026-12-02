import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bid_fakes.dart';

Map<String, dynamic> _bidJson([Map<String, dynamic> extra = const {}]) => {
  'id': 'b1',
  'announcementId': 'a1',
  'senderId': 's1',
  'travelerId': 't1',
  'status': 'ACCEPTED',
  'createdAt': '2026-11-01T00:00:00',
  'updatedAt': '2026-11-01T00:00:00',
  ...extra,
};

BidDeclaration _d(
  String stage,
  String status, {
  String by = 'SENDER',
  String id = 'x1',
  DateTime? autoConfirmAt,
}) => BidDeclaration(
  id: id,
  stage: stage,
  status: status,
  declaredBy: by,
  autoConfirmAt: autoConfirmAt,
);

void main() {
  group('BidModel.declarations', () {
    test('declarations_absentes_liste_vide', () {
      expect(BidModel.fromJson(_bidJson()).declarations, isEmpty);
      expect(
        BidModel.fromJson(_bidJson({'declarations': null})).declarations,
        isEmpty,
      );
    });

    test('déclarations lues, lignes illisibles ignorées', () {
      final bid = BidModel.fromJson(
        _bidJson({
          'declarations': [
            {
              'id': 'x1',
              'stage': 'DELIVERY',
              'status': 'PENDING',
              'declaredBy': 'TRAVELER',
              'autoConfirmAt': '2026-11-30T16:40:00',
            },
            {'stage': 'HANDOVER'},
            'pas un objet',
          ],
        }),
      );
      expect(bid.declarations, [
        _d(
          'DELIVERY',
          'PENDING',
          by: 'TRAVELER',
          autoConfirmAt: DateTime.utc(2026, 11, 30, 16, 40),
        ),
      ]);
      expect(bid.declarations.single.isDelivery, isTrue);
      expect(bid.toJson()['declarations'], hasLength(1));
    });
  });

  group('offres selon les déclarations', () {
    final departed = DateTime.now().subtract(const Duration(days: 1));

    ParcelDeclarationOffer? offer(
      List<BidDeclaration> declarations, {
      required bool isSender,
      String status = 'ACCEPTED',
    }) => parcelDeclarationOfferFor(
      fakeBid(
        status: status,
        departureAt: departed,
        declarations: declarations,
      ),
      isSender: isSender,
      available: true,
    );

    test('attente_voyageur_sans_bouton', () {
      expect(
        offer([_d('HANDOVER', 'PENDING')], isSender: true),
        ParcelDeclarationOffer.waitingTraveler,
      );
    });

    test(
      'remise démentie : retrait côté expéditeur, correction côté voyageur',
      () {
        final denied = [_d('HANDOVER', 'DENIED')];
        expect(
          offer(denied, isSender: true),
          ParcelDeclarationOffer.withdrawHandover,
        );
        expect(
          offer(denied, isSender: false),
          ParcelDeclarationOffer.correctToReceived,
        );
      },
    );

    test('corriger_masque_sur_contested', () {
      final contested = [_d('HANDOVER', 'CONTESTED')];
      expect(offer(contested, isSender: false), isNull);
      expect(offer(contested, isSender: true), isNull);
    });

    test('declarations_closes_ignorees', () {
      for (final status in [
        'CONFIRMED',
        'AUTO_CONFIRMED',
        'WITHDRAWN',
        'SUPERSEDED',
      ]) {
        expect(
          offer([_d('HANDOVER', status)], isSender: true),
          ParcelDeclarationOffer.handedOver,
          reason: status,
        );
      }
    });

    test('la plus récente compte', () {
      expect(
        offer([
          _d('HANDOVER', 'PENDING'),
          _d('HANDOVER', 'WITHDRAWN', id: 'x0'),
        ], isSender: true),
        ParcelDeclarationOffer.waitingTraveler,
      );
    });

    test('attente_expediteur : livraison déclarée par le voyageur', () {
      expect(
        offer(
          [_d('DELIVERY', 'PENDING', by: 'TRAVELER')],
          isSender: false,
          status: 'ARRIVED',
        ),
        ParcelDeclarationOffer.waitingSender,
      );
      // L'expéditeur garde « Reçu ».
      expect(
        offer(
          [_d('DELIVERY', 'PENDING', by: 'TRAVELER')],
          isSender: true,
          status: 'ARRIVED',
        ),
        ParcelDeclarationOffer.received,
      );
    });

    test('livraison démentie ou en litige : plus de bouton de livraison', () {
      for (final status in ['DENIED', 'CONTESTED']) {
        expect(
          offer(
            [_d('DELIVERY', status, by: 'TRAVELER')],
            isSender: false,
            status: 'ARRIVED',
          ),
          isNull,
          reason: status,
        );
      }
    });
  });
}
