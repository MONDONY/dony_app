import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_result.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({
  String kind = 'CONFIRM_HANDOVER',
  Map<String, dynamic> extra = const {},
}) => {
  'declarationId': 'd1',
  'kind': kind,
  'bidId': 'b1',
  'announcementId': 'a1',
  'tripLabel': 'Paris → Dakar, 28 nov.',
  'counterpartName': 'Moussa D.',
  'counterpartInitials': 'MD',
  'parcelSummary': 'Vêtements · 5 kg',
  'trackingNumber': 'YD-123',
  'declaredAt': '2026-11-28T16:40:00',
  'autoConfirmAt': null,
  'declarationPhotoUrl': null,
  ...extra,
};

void main() {
  group('invariant du constructeur', () {
    test('ligne hors Yadony sans externalParcelId : refusée', () {
      expect(
        () => PendingConfirmation(
          kind: PendingConfirmationKind.askExternalDelivery,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('autre kind sans declarationId ou sans bidId : refusé', () {
      expect(
        // Non const : l'assertion se vérifie à l'exécution.
        // ignore: prefer_const_constructors
        () => PendingConfirmation(
          kind: PendingConfirmationKind.confirmDelivery,
          bidId: 'b1',
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        // ignore: prefer_const_constructors
        () => PendingConfirmation(
          kind: PendingConfirmationKind.confirmDelivery,
          declarationId: 'd1',
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('lignes cohérentes : acceptées', () {
      expect(
        const PendingConfirmation(
          kind: PendingConfirmationKind.askExternalDelivery,
          externalParcelId: 'e1',
        ).rowKey,
        'e1',
      );
      expect(
        const PendingConfirmation(
          kind: PendingConfirmationKind.confirmDelivery,
          declarationId: 'd1',
          bidId: 'b1',
        ).rowKey,
        'd1',
      );
    });
  });

  group('PendingConfirmation.fromJson', () {
    test('kind_inconnu_rend_null', () {
      expect(
        PendingConfirmation.fromJson(_json(kind: 'SOMETHING_NEW')),
        isNull,
      );
      expect(PendingConfirmation.fromJson(_json()..remove('kind')), isNull);
    });

    test('identifiants manquants rendent null', () {
      expect(
        PendingConfirmation.fromJson(_json()..remove('declarationId')),
        isNull,
      );
      expect(PendingConfirmation.fromJson(_json()..remove('bidId')), isNull);
    });

    test('ligne hors Yadony complète décodée', () {
      final item = PendingConfirmation.fromJson({
        'kind': 'ASK_EXTERNAL_DELIVERY',
        'declarationId': null,
        'bidId': null,
        'externalParcelId': 'e1',
        'announcementId': 'a1',
        'tripLabel': 'Paris → Dakar, 28 nov.',
        'counterpartName': 'Awa S.',
        'recipientName': 'Fatou N.',
        'parcelSummary': 'Vêtements · 12 kg',
        'trackingNumber': 'DON-HY-4F2K9',
        'declaredAt': null,
        'snoozedUntil': '2026-12-06T18:00:00',
      })!;
      expect(item.kind, PendingConfirmationKind.askExternalDelivery);
      expect(item.kind.isQuestion, isTrue);
      expect(item.kind.analytics, 'ask_external_delivery');
      expect(item.declarationId, isNull);
      expect(item.bidId, isNull);
      expect(item.externalParcelId, 'e1');
      expect(item.counterpartName, 'Awa S.');
      expect(item.recipientName, 'Fatou N.');
      expect(item.parcelSummary, 'Vêtements · 12 kg');
      expect(item.trackingNumber, 'DON-HY-4F2K9');
      expect(item.tripLabel, 'Paris → Dakar, 28 nov.');
      expect(item.announcementId, 'a1');
      expect(item.snoozedUntil, DateTime.utc(2026, 12, 6, 18));
      expect(item.declaredAt, isNull);
      expect(item.rowKey, 'e1');
    });

    test('ligne hors Yadony sans externalParcelId rend null', () {
      expect(
        PendingConfirmation.fromJson({
          'kind': 'ASK_EXTERNAL_DELIVERY',
          'declarationId': null,
          'bidId': null,
        }),
        isNull,
      );
      // Les identifiants d'un colis Yadony ne remplacent pas celui du colis
      // hors Yadony.
      expect(
        PendingConfirmation.fromJson({
          'kind': 'ASK_EXTERNAL_DELIVERY',
          'declarationId': 'd1',
          'bidId': 'b1',
        }),
        isNull,
      );
    });

    test('ligne Yadony : rowKey est la déclaration', () {
      expect(PendingConfirmation.fromJson(_json())!.rowKey, 'd1');
    });

    test('champs_facultatifs_absents_acceptes', () {
      final item = PendingConfirmation.fromJson({
        'declarationId': 'd1',
        'kind': 'ASK_SENDER_HANDOVER',
        'bidId': 'b1',
      })!;
      expect(item.kind, PendingConfirmationKind.askSenderHandover);
      expect(item.parcelSummary, '');
      expect(item.announcementId, '');
      expect(item.tripLabel, '');
      expect(item.counterpartName, '');
      expect(item.trackingNumber, isNull);
      expect(item.declaredAt, isNull);
      expect(item.autoConfirmAt, isNull);
      expect(item.declarationPhotoUrl, isNull);
      expect(item.snoozedUntil, isNull);
    });

    test('dates_lues_en_utc', () {
      final item = PendingConfirmation.fromJson(
        _json(extra: {'autoConfirmAt': '2026-11-30T16:40:00Z'}),
      )!;
      expect(item.declaredAt, DateTime.utc(2026, 11, 28, 16, 40));
      expect(item.declaredAt!.isUtc, isTrue);
      expect(item.autoConfirmAt, DateTime.utc(2026, 11, 30, 16, 40));
    });

    test('snoozedUntil_lu_si_present', () {
      final item = PendingConfirmation.fromJson(
        _json(
          kind: 'ASK_SENDER_HANDOVER',
          extra: {'snoozedUntil': '2026-11-28T18:00:00'},
        ),
      )!;
      expect(item.snoozedUntil, DateTime.utc(2026, 11, 28, 18));
      final none = PendingConfirmation.fromJson(
        _json(extra: {'snoozedUntil': null}),
      )!;
      expect(none.snoozedUntil, isNull);
    });

    test('champs_d_ecran_lus', () {
      final item = PendingConfirmation.fromJson(
        _json(
          extra: {
            'handoverDeadline': '2026-11-29T10:00:00',
            'weightKg': 5,
            'contentCategory': 'Vêtements',
            'counterpartAvatarUrl': 'https://img.test/a.jpg',
            'arrivalCity': 'Dakar',
            'arrivalDate': '2026-12-03',
            'recipientName': 'Awa S.',
            'deliveryPlace': 'Aéroport de Dakar',
          },
        ),
      )!;
      expect(item.handoverDeadline, DateTime.utc(2026, 11, 29, 10));
      expect(item.weightKg, 5.0);
      expect(item.contentCategory, 'Vêtements');
      expect(item.counterpartAvatarUrl, 'https://img.test/a.jpg');
      expect(item.arrivalCity, 'Dakar');
      // Jour calendaire : ni heure ni fuseau, aucun décalage d'un jour.
      expect(item.arrivalDate!.year, 2026);
      expect(item.arrivalDate!.month, 12);
      expect(item.arrivalDate!.day, 3);
      expect(item.arrivalDate!.isUtc, isFalse);
      expect(item.arrivalDate!.toLocal().day, 3);
      expect(item.recipientName, 'Awa S.');
      expect(item.deliveryPlace, 'Aéroport de Dakar');
      expect(item.recipientInitials, 'AS');

      final decimal = PendingConfirmation.fromJson(
        _json(extra: {'weightKg': 2.5}),
      )!;
      expect(decimal.weightKg, 2.5);
      final asString = PendingConfirmation.fromJson(
        _json(extra: {'weightKg': '3.5'}),
      )!;
      expect(asString.weightKg, 3.5);
    });

    test('champs_d_ecran_absents_acceptes', () {
      const fields = [
        'handoverDeadline',
        'weightKg',
        'contentCategory',
        'counterpartAvatarUrl',
        'arrivalCity',
        'arrivalDate',
        'recipientName',
        'deliveryPlace',
      ];
      for (final field in fields) {
        final json = _json(extra: {field: null});
        final item = PendingConfirmation.fromJson(json)!;
        expect(item.handoverDeadline, isNull, reason: field);
        expect(item.weightKg, isNull, reason: field);
        expect(item.contentCategory, isNull, reason: field);
        expect(item.counterpartAvatarUrl, isNull, reason: field);
        expect(item.arrivalCity, isNull, reason: field);
        expect(item.arrivalDate, isNull, reason: field);
        expect(item.recipientName, isNull, reason: field);
        expect(item.deliveryPlace, isNull, reason: field);
        expect(item.recipientInitials, '', reason: field);
      }
    });

    test('textes vides et dates illisibles valent absents', () {
      final item = PendingConfirmation.fromJson(
        _json(
          extra: {
            'recipientName': '  ',
            'declarationPhotoUrl': '',
            'arrivalDate': 'pas-une-date',
            'declaredAt': 'pas-une-date',
          },
        ),
      )!;
      expect(item.recipientName, isNull);
      expect(item.declarationPhotoUrl, isNull);
      expect(item.arrivalDate, isNull);
      expect(item.declaredAt, isNull);
    });

    test('initiales de la contrepartie calculées si absentes', () {
      final item = PendingConfirmation.fromJson(
        _json()..remove('counterpartInitials'),
      )!;
      expect(item.counterpartInitials, 'MD');
    });

    // yadony-back #811 : mode de paiement du colis sur chaque ligne.
    test('mode de paiement lu sur tous les kind', () {
      for (final kind in PendingConfirmationKind.values) {
        final item = PendingConfirmation.fromJson(
          _json(
            kind: kind.wire,
            extra: {'paymentMethod': 'CASH', 'externalParcelId': 'e1'},
          ),
        )!;
        expect(item.paymentMethod, 'CASH', reason: kind.wire);
        expect(item.payment, PendingPayment.cash, reason: kind.wire);
      }
      final lower = PendingConfirmation.fromJson(
        _json(extra: {'paymentMethod': ' mobile_money '}),
      )!;
      expect(lower.paymentMethod, 'MOBILE_MONEY');
      expect(lower.payment, PendingPayment.heldByYadony);
    });

    test('mode de paiement absent : ancien contrat, texte neutre', () {
      final absent = PendingConfirmation.fromJson(_json())!;
      expect(absent.paymentMethod, isNull);
      expect(absent.payment, PendingPayment.unknown);
      for (final empty in [null, '', '  ', 42]) {
        final item = PendingConfirmation.fromJson(
          _json(extra: {'paymentMethod': empty}),
        )!;
        expect(item.paymentMethod, isNull, reason: '$empty');
        expect(item.payment, PendingPayment.unknown, reason: '$empty');
      }
    });

    test('le mode de paiement compte dans l égalité', () {
      final cash = PendingConfirmation.fromJson(
        _json(extra: {'paymentMethod': 'CASH'}),
      );
      final card = PendingConfirmation.fromJson(
        _json(extra: {'paymentMethod': 'STRIPE'}),
      );
      expect(cash, isNot(card));
    });
  });

  group('PendingPayment.fromWire', () {
    test('carte et mobile money passent par Yadony', () {
      expect(PendingPayment.fromWire('STRIPE'), PendingPayment.heldByYadony);
      expect(
        PendingPayment.fromWire('MOBILE_MONEY'),
        PendingPayment.heldByYadony,
      );
    });

    test('espèces', () {
      expect(PendingPayment.fromWire('CASH'), PendingPayment.cash);
    });

    test('modes anciens, inconnus ou absents : neutre', () {
      for (final method in [null, 'WAVE', 'ORANGE_MONEY', 'PAYPAL', '']) {
        expect(
          PendingPayment.fromWire(method),
          PendingPayment.unknown,
          reason: '$method',
        );
      }
    });
  });

  group('PendingConfirmationKind', () {
    test('valeurs du fil et questions', () {
      for (final kind in PendingConfirmationKind.values) {
        expect(PendingConfirmationKind.fromWire(kind.wire), kind);
      }
      expect(PendingConfirmationKind.fromWire(null), isNull);
      expect(PendingConfirmationKind.askSenderHandover.isQuestion, isTrue);
      expect(PendingConfirmationKind.askTravelerDelivery.isQuestion, isTrue);
      expect(PendingConfirmationKind.confirmDelivery.isQuestion, isFalse);
      expect(
        PendingConfirmationKind.handoverDeniedNotice.analytics,
        'handover_denied_notice',
      );
    });
  });

  test('actions_rendent_leur_valeur_du_fil', () {
    expect(DeclareAction.handedOver.wire, 'HANDED_OVER');
    expect(DeclareAction.delivered.wire, 'DELIVERED');
    expect(DeclareAction.received.wire, 'RECEIVED');
    expect(DeclareAction.handedOver.analytics, 'handed_over');
    expect(RespondAction.notYet.wire, 'NOT_YET');
    expect(RespondAction.confirm.wire, 'CONFIRM');
    expect(RespondAction.deny.wire, 'DENY');
    expect(RespondAction.contest.wire, 'CONTEST');
    expect(RespondAction.withdraw.wire, 'WITHDRAW');
    expect(RespondAction.correctToReceived.wire, 'CORRECT_TO_RECEIVED');
    expect(RespondAction.acknowledge.wire, 'ACKNOWLEDGE');
    expect(RespondAction.correctToReceived.analytics, 'correct_to_received');
  });

  test('DeclarationResult.fromJson', () {
    final result = DeclarationResult.fromJson(const {
      'id': 'd1',
      'bidId': 'b1',
      'stage': 'DELIVERY',
      'status': 'PENDING',
      'autoConfirmAt': '2026-12-01T10:00:00',
    });
    expect(result.id, 'd1');
    expect(result.bidId, 'b1');
    expect(result.stage, 'DELIVERY');
    expect(result.status, 'PENDING');
    expect(result.autoConfirmAt, DateTime.utc(2026, 12, 1, 10));
    final bare = DeclarationResult.fromJson(const {'id': 'd2'});
    expect(bare.bidId, '');
    expect(bare.autoConfirmAt, isNull);
  });
}
