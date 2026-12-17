import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:flutter_test/flutter_test.dart';

ConversationModel _model({
  String? parcelStatus = 'PENDING',
  String? role = 'Expéditeur',
  String kind = 'SENDER_TRAVELER',
  String? bidId = 'b1',
  bool readOnly = false,
  bool messagesPurged = false,
}) => ConversationModel.fromJson({
  'id': 'c1',
  'firestoreConversationId': 'fs1',
  'otherParticipant': {'id': 'u2', 'name': 'Awa', 'role': role},
  'kind': kind,
  'bidId': bidId,
  'parcelStatus': parcelStatus,
  'readOnly': readOnly,
  'messagesPurged': messagesPurged,
});

void main() {
  group('ConversationModel.awaitsTravelerDecision', () {
    test('vrai : voyageur, demande en attente', () {
      expect(_model().awaitsTravelerDecision, isTrue);
    });

    test(
      'vrai : voyageur, paiement par carte autorisé en attente de réponse',
      () {
        expect(
          _model(parcelStatus: 'PAYMENT_ESCROWED').awaitsTravelerDecision,
          isTrue,
        );
      },
    );

    test('faux : demande déjà acceptée, refusée ou en négociation de prix', () {
      for (final status in ['ACCEPTED', 'REJECTED', 'NEGOTIATING', 'EXPIRED']) {
        expect(
          _model(parcelStatus: status).awaitsTravelerDecision,
          isFalse,
          reason: status,
        );
      }
    });

    test('faux : côté expéditeur (l\'autre est le voyageur)', () {
      expect(_model(role: 'Voyageur').awaitsTravelerDecision, isFalse);
    });

    test('faux : rôle de l\'interlocuteur inconnu (ancien back)', () {
      expect(_model(role: null).awaitsTravelerDecision, isFalse);
    });

    test('faux : question avant réservation et conversation destinataire', () {
      expect(_model(kind: 'INQUIRY').awaitsTravelerDecision, isFalse);
      expect(
        _model(kind: 'RECIPIENT_TRAVELER').awaitsTravelerDecision,
        isFalse,
      );
    });

    test('faux : sans bidId ni statut du colis', () {
      expect(_model(bidId: null).awaitsTravelerDecision, isFalse);
      expect(_model(parcelStatus: null).awaitsTravelerDecision, isFalse);
    });

    test('faux : fil en lecture seule ou messages effacés', () {
      expect(_model(readOnly: true).awaitsTravelerDecision, isFalse);
      expect(_model(messagesPurged: true).awaitsTravelerDecision, isFalse);
    });
  });
}
