import 'package:dony/features/notifications/notification_route_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const bidId = 'b1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const announcementId = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const threadId = 'c1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const requestId = 'd1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const packageRequestId = 'e1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const conversationId = 'f1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const cancellationId = '123e4567-e89b-12d3-a456-426614174000';

  group('resolveNotificationRoute — types déjà routés côté bid', () {
    for (final type in [
      'PARCEL_REFUSED',
      'CONFIRMATION_CODE_READY',
      'CONFIRMATION_CODE_BLOCKED',
      'DELIVERY_NOSHOW_REPORTED',
      'BID_CANCELLED_BEFORE_PAYMENT',
    ]) {
      test('$type routes to bid detail', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId',
        );
      });

      test('$type without bidId returns null', () {
        expect(resolveNotificationRoute(type, {}), isNull);
      });
    }
  });

  // Déclaration d'absence de l'expéditeur levée par le scan de départ
  // (expéditeur) : la fiche du colis, comme le lien `bids/{id}` du back.
  group('resolveNotificationRoute — absence levée par le scan', () {
    test('SENDER_NOSHOW_WITHDRAWN ouvre la fiche du colis', () {
      expect(
        resolveNotificationRoute('SENDER_NOSHOW_WITHDRAWN', {
          'bidId': bidId,
          'cancellationId': cancellationId,
        }),
        '/bids/$bidId',
      );
    });

    test('sans bidId valide : aucune route', () {
      expect(resolveNotificationRoute('SENDER_NOSHOW_WITHDRAWN', {}), isNull);
      expect(
        resolveNotificationRoute('SENDER_NOSHOW_WITHDRAWN', {
          'bidId': '../admin',
        }),
        isNull,
      );
    });
  });

  // File d'avis après livraison (yadony-back #833) : le back n'envoie qu'un
  // bidId (jamais de ratingRequestId), la fiche du colis ouvre la file.
  group('resolveNotificationRoute — avis après livraison', () {
    for (final type in ['DELIVERY_CONFIRMED', 'RATING_REQUESTED']) {
      test('$type ouvre le colis avec action=rate', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId?action=rate',
        );
      });
    }

    test('DELIVERY_CONFIRMED sans bidId valide n\'ouvre rien', () {
      expect(resolveNotificationRoute('DELIVERY_CONFIRMED', {}), isNull);
      expect(
        resolveNotificationRoute('DELIVERY_CONFIRMED', {'bidId': '../x'}),
        isNull,
      );
    });

    test('RATING_REQUESTED sans bidId valide ouvre la file', () {
      expect(
        resolveNotificationRoute('RATING_REQUESTED', {}),
        '/ratings/pending?source=push',
      );
      expect(
        resolveNotificationRoute('RATING_REQUESTED', {'bidId': '../x'}),
        '/ratings/pending?source=push',
      );
    });

    test('RATING_REMINDER ouvre la file, sans colis', () {
      expect(
        resolveNotificationRoute('RATING_REMINDER', {}),
        '/ratings/pending?source=reminder',
      );
      expect(
        resolveNotificationRoute('RATING_REMINDER', {'bidId': bidId}),
        '/ratings/pending?source=reminder',
      );
    });
  });

  // Notifications qui ouvrent la fiche colis du voyageur : sans bidId valide,
  // aucune cible (jamais une fiche vide).
  group('resolveNotificationRoute — fiche colis voyageur', () {
    for (final type in [
      'BID_ACCEPTED',
      'PAYMENT_RELEASED',
      'DISPUTE_OPENED',
      'BID_EXPIRED',
      'MOBILE_MONEY_PAYMENT_CONFIRMED',
      'HANDOVER_REMINDER_H2',
      'TRIP_RESCHEDULED',
      'TRIP_RESCHEDULE_KEPT',
      'TRIP_RESCHEDULE_WITHDRAWN',
      'RECIPIENT_CHANGED',
      'PARCEL_RETURNED',
      'PARCEL_RETURN_TO_SENDER',
      'RETURN_DEADLINE_WARNING',
      'RETURN_DEADLINE_EXPIRED',
    ]) {
      test('$type ouvre /bids/{bidId}, sans paramètre de focus', () {
        final route = resolveNotificationRoute(type, {'bidId': bidId});
        expect(route, '/bids/$bidId');
        expect(route, isNot(contains('?')));
      });

      test('$type avec un bidId invalide n\'ouvre pas la fiche', () {
        expect(
          resolveNotificationRoute(type, {'bidId': '../x'}),
          isNot(startsWith('/bids/')),
        );
      });
    }

    test('BID_REJECTED : le rematch passe avant la fiche, sinon la fiche', () {
      expect(
        resolveNotificationRoute('BID_REJECTED', {
          'bidId': bidId,
          'cancellationId': cancellationId,
        }),
        '/cancellations/$cancellationId/rematch',
      );
      expect(
        resolveNotificationRoute('BID_REJECTED', {'bidId': bidId}),
        '/bids/$bidId',
      );
      expect(resolveNotificationRoute('BID_REJECTED', {}), isNull);
    });

    test('seules les trois notifications de modification amènent la carte '
        '(?action=amendment), les autres ouvrent la fiche', () {
      for (final type in [
        'BID_AMENDMENT_REQUESTED',
        'BID_AMENDMENT_REMINDER',
        'BID_AMENDMENT_ACCEPTED',
      ]) {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId?action=amendment',
        );
      }
      expect(
        resolveNotificationRoute('BID_SUPPLEMENT_PAID', {'bidId': bidId}),
        '/bids/$bidId',
      );
    });
  });

  group('resolveNotificationRoute — supplément de prix', () {
    test('BID_SUPPLEMENT_REQUESTED ouvre la fiche sur l\'encart', () {
      expect(
        resolveNotificationRoute('BID_SUPPLEMENT_REQUESTED', {
          'bidId': bidId,
          'supplementId': cancellationId,
        }),
        '/bids/$bidId?action=supplement',
      );
      expect(
        resolveNotificationRoute('BID_SUPPLEMENT_REQUESTED', {
          'bidId': '../admin',
        }),
        isNull,
      );
    });

    // Refus et expiration vont au voyageur (l'expiration aussi à l'expéditeur,
    // même type) : sa carte porte « Le colis ne correspond pas ». Côté
    // expéditeur la carte du supplément expiré existe aussi, le paramètre
    // l'y amène sans effet gênant.
    for (final type in ['BID_SUPPLEMENT_DECLINED', 'BID_SUPPLEMENT_EXPIRED']) {
      test('$type amène la carte du supplément (?action=supplement)', () {
        expect(
          resolveNotificationRoute(type, {
            'bidId': bidId,
            'supplementId': cancellationId,
          }),
          '/bids/$bidId?action=supplement',
        );
        expect(resolveNotificationRoute(type, {}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': '../admin'}), isNull);
      });
    }

    for (final type in [
      'BID_SUPPLEMENT_PAID',
      'BID_SUPPLEMENT_WITHDRAWN',
      'BID_SUPPLEMENT_REFUNDED',
      'BID_SUPPLEMENT_PAID_OUT',
    ]) {
      test('$type ouvre la fiche du colis', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId',
        );
        expect(resolveNotificationRoute(type, {}), isNull);
      });
    }
  });

  group('resolveNotificationRoute — modification de colis', () {
    for (final type in [
      'BID_AMENDMENT_REQUESTED',
      'BID_AMENDMENT_REMINDER',
      'BID_AMENDMENT_ACCEPTED',
    ]) {
      test(
        '$type ouvre la fiche sur la carte (amendmentRequested_routesWithAction)',
        () {
          expect(
            resolveNotificationRoute(type, {'bidId': bidId}),
            '/bids/$bidId?action=amendment',
          );
        },
      );
    }

    for (final type in [
      'BID_AMENDMENT_DECLINED',
      'BID_AMENDMENT_CANCELLED',
      'BID_AMENDMENT_EXPIRED',
      'BID_AMENDMENT_NOT_BROUGHT',
      'BID_AMENDMENT_REFUNDED',
    ]) {
      test('$type ouvre la fiche du colis (amendmentDeclined_routesToBid)', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId',
        );
      });
    }

    for (final type in ['BID_AMENDMENT_REQUESTED', 'BID_AMENDMENT_DECLINED']) {
      test('$type sans UUID valide → null (amendment_invalidUuid_null)', () {
        expect(resolveNotificationRoute(type, {}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': '../admin'}), isNull);
      });
    }
  });

  group('resolveNotificationRoute — BID_EXPIRED', () {
    test('avec bidId → la demande', () {
      expect(
        resolveNotificationRoute('BID_EXPIRED', {
          'bidId': bidId,
          'announcementId': announcementId,
        }),
        '/bids/$bidId',
      );
    });

    // Back #459 : demande carte jamais payée, supprimée à la date limite de
    // dépôt. Plus de bidId, le trajet à la place.
    test('sans bidId, avec le trajet → fiche publique du trajet', () {
      expect(
        resolveNotificationRoute('BID_EXPIRED', {
          'type': 'BID_EXPIRED',
          'reason': 'HANDOVER_DEADLINE_PASSED',
          'announcementId': announcementId,
        }),
        '/traveler/$announcementId',
      );
    });

    test('ni demande ni trajet → Mes envois (onglet Suivi)', () {
      expect(resolveNotificationRoute('BID_EXPIRED', {}), '/tracking');
      expect(isShellTabRoute('/tracking'), isTrue);
    });

    test('identifiants invalides → Mes envois, jamais une route forgée', () {
      expect(
        resolveNotificationRoute('BID_EXPIRED', {
          'bidId': '../admin',
          'announcementId': '../admin',
        }),
        '/tracking',
      );
    });
  });

  group(
    'resolveNotificationRoute — MM_PAYMENT_PENDING (paiement mobile money)',
    () {
      // Le paiement mobile money attend un dépôt (PIN opérateur ou redirection
      // Wave) : la notification doit rouvrir directement l'écran d'attente qui
      // relance/sonde ce dépôt, pas le simple détail du bid.
      test('MM_PAYMENT_PENDING routes to the mobile money awaiting screen', () {
        expect(
          resolveNotificationRoute('MM_PAYMENT_PENDING', {'bidId': bidId}),
          '/bids/$bidId/mobile-money/awaiting',
        );
      });

      test('MM_PAYMENT_PENDING without bidId returns null', () {
        expect(resolveNotificationRoute('MM_PAYMENT_PENDING', {}), isNull);
      });

      test('MM_PAYMENT_PENDING rejects an invalid bidId', () {
        expect(
          resolveNotificationRoute('MM_PAYMENT_PENDING', {'bidId': '../admin'}),
          isNull,
        );
      });
    },
  );

  group('resolveNotificationRoute — nouveaux événements transactionnels', () {
    for (final type in [
      'HANDOVER_REMINDER_H2',
      'MOBILE_MONEY_PAYMENT_CONFIRMED',
      'PARCEL_RETURNED',
      'RETURN_DEADLINE_WARNING',
      'RETURN_DEADLINE_EXPIRED',
      'TRIP_ARRIVED',
      'TRIP_RESCHEDULED',
      'TRIP_RESCHEDULE_KEPT',
      'TRIP_RESCHEDULE_WITHDRAWN',
    ]) {
      test('$type routes to bid detail', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId',
        );
      });

      test('$type rejects an invalid bidId', () {
        expect(resolveNotificationRoute(type, {'bidId': '../admin'}), isNull);
      });
    }

    // Push d'un back antérieur à yadony-back #334, sans bidId.
    test('TRIP_ARRIVED without bidId has no dedicated route', () {
      expect(
        resolveNotificationRoute('TRIP_ARRIVED', {'announcementId': bidId}),
        isNull,
      );
    });

    test('KYC_VERIFIED routes to KYC status', () {
      expect(resolveNotificationRoute('KYC_VERIFIED', {}), '/kyc/status');
    });

    test('KYC_ACTION_REQUIRED routes to KYC verification', () {
      expect(
        resolveNotificationRoute('KYC_ACTION_REQUIRED', {}),
        '/kyc/verify',
      );
    });

    for (final type in ['DISPUTE_UPDATED', 'DISPUTE_RESOLVED']) {
      test('$type routes to disputes list', () {
        expect(resolveNotificationRoute(type, {}), '/disputes');
      });
    }
  });

  group('resolveNotificationRoute — négociation de prix sur un trajet', () {
    // Le back émet `bid_negotiation_*` avec un bidId : ni le préfixe
    // `negotiation` ni les cas BID_* ne le couvraient, et la proposition,
    // la contre-offre et l'acceptation ouvraient une notification inerte.
    for (final type in ['bid_negotiation_message', 'bid_negotiation_expired']) {
      test('$type routes to the trip negotiation thread', () {
        expect(
          resolveNotificationRoute(type, {
            'bidId': bidId,
            'announcementId': announcementId,
            'kind': 'ACCEPT',
          }),
          '/bids/$bidId/negotiation',
        );
      });

      test('$type without a valid bidId returns null', () {
        expect(resolveNotificationRoute(type, {'bidId': '../x'}), isNull);
        expect(resolveNotificationRoute(type, {}), isNull);
      });
    }
  });

  group('resolveNotificationRoute — commission d un accord en especes', () {
    // FLUTTER-H7 : le fil porte le bouton « Régler les frais de service ».
    test('BID_NEGOTIATION_COMMISSION_DUE routes to the trip thread', () {
      expect(
        resolveNotificationRoute('BID_NEGOTIATION_COMMISSION_DUE', {
          'bidId': bidId,
          'announcementId': announcementId,
        }),
        '/bids/$bidId/negotiation',
      );
    });

    test('BID_NEGOTIATION_COMMISSION_DUE without a valid bidId is inert', () {
      expect(
        resolveNotificationRoute('BID_NEGOTIATION_COMMISSION_DUE', {
          'bidId': '../x',
        }),
        isNull,
      );
    });

    test('ancien back : BID_CREATED garde la demande', () {
      expect(
        resolveNotificationRoute('BID_CREATED', {'bidId': bidId}),
        '/demandes?bid=$bidId',
      );
    });
  });

  group('resolveNotificationRoute — négociation', () {
    test('negotiation (relance/annulation) routes to thread page', () {
      expect(
        resolveNotificationRoute('negotiation', {'threadId': threadId}),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_expired routes to thread page', () {
      expect(
        resolveNotificationRoute('negotiation_expired', {'threadId': threadId}),
        '/negotiations/$threadId',
      );
    });

    // Commission en attente : le fil porte le CTA de règlement (bouton +
    // sheet de recharge le cas échéant), pas de détour nécessaire.
    test('negotiation_commission_pending routes to the thread', () {
      expect(
        resolveNotificationRoute('negotiation_commission_pending', {
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    // Décision 2 (lot 2 mobile money) : le back envoie le même type au
    // voyageur et à l'expéditeur, tous deux avec threadId + packageRequestId.
    // Les deux DOIVENT ouvrir le fil et jamais l'écran d'attente, sinon un
    // voyageur poussé dessus y déclencherait une initiation de paiement
    // interdite.
    test('negotiation_deposit_pending routes to the thread', () {
      expect(
        resolveNotificationRoute('negotiation_deposit_pending', {
          'threadId': threadId,
          'packageRequestId': packageRequestId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_deposit_reverted routes to the thread', () {
      expect(
        resolveNotificationRoute('negotiation_deposit_reverted', {
          'threadId': threadId,
          'packageRequestId': packageRequestId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('request_expired routes to the sender package request', () {
      expect(
        resolveNotificationRoute('request_expired', {
          'packageRequestId': packageRequestId,
        }),
        '/package-requests/$packageRequestId',
      );
    });

    test('request_expired without packageRequestId returns null', () {
      expect(resolveNotificationRoute('request_expired', {}), isNull);
    });
  });

  group('resolveNotificationRoute — TRAVELER_INVITE', () {
    test('routes to the public package request screen', () {
      expect(
        resolveNotificationRoute('TRAVELER_INVITE', {
          'announcementId': announcementId,
          'requestId': requestId,
        }),
        '/package-requests/$requestId/public',
      );
    });

    test('without valid requestId returns null', () {
      expect(
        resolveNotificationRoute('TRAVELER_INVITE', {
          'announcementId': announcementId,
        }),
        isNull,
      );
    });
  });

  group('resolveNotificationRoute — SENDER_INVITE', () {
    test('voyageur invité → détail public de la demande', () {
      expect(
        resolveNotificationRoute('SENDER_INVITE', {
          'requestId': '3f2b8a4e-1d2c-4b5a-9e8f-0a1b2c3d4e5f',
          'announcementId': '9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d',
        }),
        '/package-requests/3f2b8a4e-1d2c-4b5a-9e8f-0a1b2c3d4e5f/public',
      );
    });

    test('requestId invalide → pas de route', () {
      expect(
        resolveNotificationRoute('SENDER_INVITE', {'requestId': 'x'}),
        isNull,
      );
    });
  });

  group('resolveNotificationRoute — TRIP_IN_PROGRESS', () {
    test('routes to the traveler\'s own trip detail', () {
      expect(
        resolveNotificationRoute('TRIP_IN_PROGRESS', {
          'announcementId': announcementId,
        }),
        '/announcements/$announcementId/trip',
      );
    });

    test('without announcementId returns null', () {
      expect(resolveNotificationRoute('TRIP_IN_PROGRESS', {}), isNull);
    });
  });

  group('resolveNotificationRoute — rappels de suivi du voyageur', () {
    test('departureAndArrivalPromptsOpenTripScreen', () {
      for (final type in ['TRIP_DEPARTURE_PROMPT', 'TRIP_ARRIVAL_PROMPT']) {
        expect(
          resolveNotificationRoute(type, {'announcementId': announcementId}),
          '/announcements/$announcementId/trip',
        );
      }
    });

    test('promptsWithInvalidIdResolveToNull', () {
      for (final type in ['TRIP_DEPARTURE_PROMPT', 'TRIP_ARRIVAL_PROMPT']) {
        expect(resolveNotificationRoute(type, {}), isNull);
        expect(
          resolveNotificationRoute(type, {'announcementId': 'pas-un-uuid'}),
          isNull,
        );
      }
    });
  });

  group('resolveNotificationRoute — NEW_MESSAGE', () {
    test(
      'with a valid conversationId deep-links to the exact conversation',
      () {
        expect(
          resolveNotificationRoute('NEW_MESSAGE', {
            'conversationId': conversationId,
          }),
          '/conversations/$conversationId',
        );
      },
    );

    test('without conversationId falls back to the conversation list', () {
      expect(resolveNotificationRoute('NEW_MESSAGE', {}), '/messages');
    });

    test(
      'with a non-UUID conversationId falls back to the conversation list',
      () {
        expect(
          resolveNotificationRoute('NEW_MESSAGE', {
            'conversationId': '../../evil',
          }),
          '/messages',
        );
      },
    );
  });

  group('resolveNotificationRoute — TRIP_CANCELLED', () {
    test('with a valid cancellationId routes to rematch screen', () {
      expect(
        resolveNotificationRoute('TRIP_CANCELLED', {
          'cancellationId': cancellationId,
        }),
        '/cancellations/$cancellationId/rematch',
      );
    });

    test('with only a bidId routes to bid detail', () {
      expect(
        resolveNotificationRoute('TRIP_CANCELLED', {'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('with no id at all falls back to shipments history', () {
      expect(
        resolveNotificationRoute('TRIP_CANCELLED', {}),
        '/profile/shipments/history',
      );
    });
  });

  group('resolveNotificationRoute — PARCEL_RETURN_REQUIRED (FLUTTER-FK)', () {
    test('avec un bidId, ouvre la fiche du colis (code de retour)', () {
      expect(
        resolveNotificationRoute('PARCEL_RETURN_REQUIRED', {'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('sans bidId, repli sur l\'historique des envois', () {
      expect(
        resolveNotificationRoute('PARCEL_RETURN_REQUIRED', {}),
        '/profile/shipments/history',
      );
    });

    test('bidId invalide : jamais intégré à la route', () {
      expect(
        resolveNotificationRoute('PARCEL_RETURN_REQUIRED', {
          'bidId': '../admin',
        }),
        '/profile/shipments/history',
      );
    });
  });

  group('resolveNotificationRoute — PARCEL_RETURN_TO_SENDER', () {
    test('avec un bidId, ouvre la fiche du colis à rendre', () {
      expect(
        resolveNotificationRoute('PARCEL_RETURN_TO_SENDER', {'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('sans bidId valide, aucune route', () {
      expect(resolveNotificationRoute('PARCEL_RETURN_TO_SENDER', {}), isNull);
      expect(
        resolveNotificationRoute('PARCEL_RETURN_TO_SENDER', {
          'bidId': '../admin',
        }),
        isNull,
      );
    });
  });

  group('resolveNotificationRoute — sans ressource dédiée', () {
    test('ACCOUNT_SUSPENDED routes to the suspended-account screen', () {
      expect(
        resolveNotificationRoute('ACCOUNT_SUSPENDED', {}),
        '/account/disabled',
      );
    });

    test('BANK_PAYOUT_* (arrivé, échoué, futur type) ouvre « Mon argent »', () {
      for (final type in [
        'BANK_PAYOUT_PAID',
        'BANK_PAYOUT_FAILED',
        'BANK_PAYOUT_IN_TRANSIT',
      ]) {
        expect(resolveNotificationRoute(type, {}), '/payments/money');
        expect(
          resolveNotificationRoute(type, {
            'bidId': '11111111-2222-3333-4444-555555555555',
          }),
          '/payments/money',
        );
      }
    });

    test('type inconnu proche (BANK_PAYOUT sans suffixe) : aucune cible', () {
      expect(resolveNotificationRoute('BANK_PAYOUT', {}), isNull);
      expect(resolveNotificationRoute('bank_payout_paid', {}), isNull);
    });

    test('CARD_EXPIRING routes to the commission card management screen', () {
      expect(
        resolveNotificationRoute('CARD_EXPIRING', {}),
        '/payments/commission-method',
      );
    });

    test('wallet_topup_confirmed / wallet_topup_failed open the wallet', () {
      // Types en minuscules, tels qu'envoyés par le back (recharge mobile
      // money confirmée ou refusée).
      expect(
        resolveNotificationRoute('wallet_topup_confirmed', {}),
        '/payments/wallet',
      );
      expect(
        resolveNotificationRoute('wallet_topup_failed', {}),
        '/payments/wallet',
      );
    });

    test('PROMO has no known target and returns null', () {
      expect(resolveNotificationRoute('PROMO', {}), isNull);
    });

    test('unknown type returns null', () {
      expect(resolveNotificationRoute('SOMETHING_NEW', {}), isNull);
    });

    test('null type returns null', () {
      expect(resolveNotificationRoute(null, {}), isNull);
    });
  });

  group('resolveNotificationRoute — FLIGHT_PRICE_ALERT', () {
    test(
      'alerte prix d\'un billet → vols trouvés de l\'alerte, hors shell',
      () {
        final route = resolveNotificationRoute('FLIGHT_PRICE_ALERT', {
          'alertId': '0a1b2c3d-e5f6-7890-abcd-ef1234567890',
          'origin': 'PAR',
          'destination': 'ABJ',
        });
        expect(
          route,
          '/flights/alerts/0a1b2c3d-e5f6-7890-abcd-ef1234567890/offers'
          '?source=notification',
        );
        expect(isShellTabRoute(route!), isFalse);
      },
    );

    test('sans identifiant valide → liste des alertes', () {
      expect(
        resolveNotificationRoute('FLIGHT_PRICE_ALERT', {'alertId': '../x'}),
        '/flights/alerts',
      );
      expect(
        resolveNotificationRoute('FLIGHT_PRICE_ALERT', const {}),
        '/flights/alerts',
      );
    });

    test('Billets n\'est plus un onglet du shell : il vit dans Activités', () {
      expect(isShellTabRoute('/flights'), isFalse);
      expect(isShellTabRoute('/announcements'), isTrue);
    });
  });

  group('resolveNotificationRoute — TRIP_SPACE_FREED (FLUTTER-JH)', () {
    test('place libérée sur un trajet suivi → détail du trajet', () {
      expect(
        resolveNotificationRoute('TRIP_SPACE_FREED', {
          'announcementId': announcementId,
        }),
        '/traveler/$announcementId',
      );
    });

    test('sans id de trajet valide → aucune route', () {
      expect(
        resolveNotificationRoute('TRIP_SPACE_FREED', {'announcementId': 'x'}),
        isNull,
      );
    });
  });

  group('resolveNotificationRoute — SEARCH_SUGGESTION (back #703)', () {
    test('trajet publié après une recherche sans résultat → son détail', () {
      expect(
        resolveNotificationRoute('SEARCH_SUGGESTION', {
          'announcementId': announcementId,
          'corridor': 'Paris → Abidjan',
        }),
        '/traveler/$announcementId',
      );
    });

    test('sans id de trajet valide → aucune route', () {
      expect(
        resolveNotificationRoute('SEARCH_SUGGESTION', {'announcementId': 'x'}),
        isNull,
      );
      expect(resolveNotificationRoute('SEARCH_SUGGESTION', {}), isNull);
    });
  });

  group('resolveNotificationRoute — CORRIDOR_ALERT', () {
    const alertId = '0a1b2c3d-e5f6-7890-abcd-ef1234567890';

    test('match instantané (un trajet) → détail du trajet', () {
      expect(
        resolveNotificationRoute('CORRIDOR_ALERT', {
          'announcementId': announcementId,
          'alertId': alertId,
        }),
        '/traveler/$announcementId',
      );
    });

    test('match instantané (un colis) → détail public du colis', () {
      expect(
        resolveNotificationRoute('CORRIDOR_ALERT', {
          'requestId': requestId,
          'alertId': alertId,
        }),
        '/package-requests/$requestId/public',
      );
    });

    test('digest (plusieurs matchs, pas de trajet) → correspondances', () {
      expect(
        resolveNotificationRoute('CORRIDOR_ALERT', {'alertId': alertId}),
        '/corridor-alerts/$alertId/matches',
      );
    });

    test('sans id valide → null', () {
      expect(
        resolveNotificationRoute('CORRIDOR_ALERT', {'alertId': '../x'}),
        isNull,
      );
      expect(resolveNotificationRoute('CORRIDOR_ALERT', {}), isNull);
    });
  });

  group('resolveNotificationRoute — SUPPORT_MESSAGE', () {
    const ticketId = 'f47ac10b-58cc-4372-a567-0e02b2c3d479';

    test('avec ticketId UUID valide → détail du ticket', () {
      expect(
        resolveNotificationRoute('SUPPORT_MESSAGE', {'ticketId': ticketId}),
        '/support/tickets/$ticketId',
      );
    });

    test('ticketId absent ou non-UUID → repli /support', () {
      expect(resolveNotificationRoute('SUPPORT_MESSAGE', {}), '/support');
      expect(
        resolveNotificationRoute('SUPPORT_MESSAGE', {'ticketId': 'not-a-uuid'}),
        '/support',
      );
      expect(
        resolveNotificationRoute('SUPPORT_MESSAGE', {'ticketId': '../admin'}),
        '/support',
      );
    });
  });

  group('resolveNotificationRoute — destinataire avec l\'app (lot 2)', () {
    for (final type in [
      'RECIPIENT_PARCEL_INCOMING',
      'RECIPIENT_PARCEL_DEPARTED',
      'RECIPIENT_PARCEL_ARRIVED',
      'RECIPIENT_PARCEL_DELIVERED',
      'RECIPIENT_PARCEL_CANCELLED',
      'RECIPIENT_PARCEL_RESCHEDULED',
      'RECIPIENT_PICKUP_UPDATED',
      'RECIPIENT_CODE_READY',
    ]) {
      test('$type ouvre le colis à recevoir', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/receptions/$bidId',
        );
      });

      test('$type sans bidId UUID : aucune route', () {
        expect(resolveNotificationRoute(type, {}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': '../admin'}), isNull);
      });
    }

    test('RECIPIENT_CHANGED ouvre le colis du voyageur', () {
      expect(
        resolveNotificationRoute('RECIPIENT_CHANGED', {'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('RECIPIENT_CHANGED sans bidId valide : aucune cible', () {
      expect(
        resolveNotificationRoute('RECIPIENT_CHANGED', {'bidId': '../x'}),
        isNull,
      );
    });

    test('RECIPIENT_INVITATION ouvre les demandes d\'expéditeurs', () {
      expect(
        resolveNotificationRoute('RECIPIENT_INVITATION', {}),
        '/recipient-invitations',
      );
    });

    test('RECIPIENT_INVITATION_ACCEPTED ouvre le carnet', () {
      expect(
        resolveNotificationRoute('RECIPIENT_INVITATION_ACCEPTED', {}),
        '/profile/recipients',
      );
    });

    test('RECIPIENT_INVITATION_DECLINED ouvre le carnet', () {
      expect(
        resolveNotificationRoute('RECIPIENT_INVITATION_DECLINED', {}),
        '/profile/recipients',
      );
    });

    test('RECIPIENT_INVITATION_REMOVED ouvre les expéditeurs autorisés', () {
      expect(
        resolveNotificationRoute('RECIPIENT_INVITATION_REMOVED', {}),
        '/recipient-invitations',
      );
    });

    test('RECIPIENT_PARCEL_ANNOUNCED ouvre le colis rattaché', () {
      expect(
        resolveNotificationRoute('RECIPIENT_PARCEL_ANNOUNCED', {
          'bidId': bidId,
        }),
        '/receptions/$bidId',
      );
      // Sans bidId valide, pas de route forgée.
      expect(
        resolveNotificationRoute('RECIPIENT_PARCEL_ANNOUNCED', {
          'bidId': '../admin',
        }),
        isNull,
      );
    });

    test('RECIPIENT_PARCEL_REASSIGNED ouvre l\'onglet Suivi', () {
      final route = resolveNotificationRoute('RECIPIENT_PARCEL_REASSIGNED', {
        'bidId': bidId,
      });
      expect(route, '/tracking');
      expect(isShellTabRoute(route!), isTrue);
    });

    for (final type in [
      'RECIPIENT_CONFIRMED',
      'RECIPIENT_DECLINED',
      'RECIPIENT_WITHDRAWN',
      'RECIPIENT_REPLACEMENT_REQUESTED',
    ]) {
      test('$type ouvre le détail d\'envoi de l\'expéditeur', () {
        expect(
          resolveNotificationRoute(type, {'bidId': bidId}),
          '/bids/$bidId',
        );
      });

      test('$type sans bidId : aucune route', () {
        expect(resolveNotificationRoute(type, {}), isNull);
      });
    }
  });

  group('isShellTabRoute', () {
    test('shell tabs use go()', () {
      for (final tab in [
        '/home',
        '/announcements',
        '/tracking',
        '/messages',
        '/profile',
      ]) {
        expect(isShellTabRoute(tab), isTrue, reason: tab);
      }
    });

    test('detail routes use push()', () {
      for (final route in [
        '/bids/$bidId',
        '/negotiations/$threadId',
        '/conversations/$conversationId',
        '/package-requests/$requestId/public',
        '/cancellations/$cancellationId/rematch',
      ]) {
        expect(isShellTabRoute(route), isFalse, reason: route);
      }
    });
  });

  test('REFERRAL_REWARD_AVAILABLE ouvre l\'écran Parrainage', () {
    expect(
      resolveNotificationRoute('REFERRAL_REWARD_AVAILABLE', {
        'invitationId': '0b6c2a52-1d2f-4a7e-9b1e-3c4d5e6f7a8b',
        'route': '/profile/referral',
      }),
      '/profile/referral',
    );
    expect(isShellTabRoute('/profile/referral'), isFalse);
  });

  test('WHEEL_READY ouvre la roue', () {
    expect(resolveNotificationRoute('WHEEL_READY', {}), '/profile/wheel');
    expect(isShellTabRoute('/profile/wheel'), isFalse);
  });

  test('resolves_referralWelcome_toSendIntroRoute', () {
    expect(
      resolveNotificationRoute('REFERRAL_WELCOME', {
        'route': '/parcels/send-intro',
      }),
      '/parcels/send-intro',
    );
    // Type seul, sans champ route : la cible vient du type.
    expect(
      resolveNotificationRoute('REFERRAL_WELCOME', {}),
      '/parcels/send-intro',
    );
    expect(isShellTabRoute('/parcels/send-intro'), isFalse);
  });

  test('un type inconnu retombe sur null sans exception', () {
    expect(
      resolveNotificationRoute('TYPE_QUI_NEXISTE_PAS', {
        'route': '/parcels/send-intro',
      }),
      isNull,
    );
  });

  test('FIRST_ACTION_REMINDER ouvre les premiers pas', () {
    expect(
      resolveNotificationRoute('FIRST_ACTION_REMINDER', {}),
      '/first-steps',
    );
  });

  group('resolveNotificationRoute — CALL_MISSED', () {
    test('ouvre la conversation pour rappeler', () {
      expect(
        resolveNotificationRoute('CALL_MISSED', {
          'conversationId': '11111111-2222-3333-4444-555555555555',
        }),
        '/conversations/11111111-2222-3333-4444-555555555555',
      );
    });

    test('sans identifiant valide : la messagerie', () {
      expect(
        resolveNotificationRoute('CALL_MISSED', {'conversationId': 'x'}),
        '/messages',
      );
      expect(resolveNotificationRoute('CALL_MISSED', {}), '/messages');
    });
  });

  // FLUTTER-G2 (back #461) : la demande du voyageur ouvre la fiche du colis
  // directement sur la régénération du code.
  test('CONFIRMATION_CODE_REQUESTED ouvre la régénération du code', () {
    const bidId = '123e4567-e89b-12d3-a456-426614174000';
    expect(
      resolveNotificationRoute('CONFIRMATION_CODE_REQUESTED', {'bidId': bidId}),
      '/bids/$bidId?action=new-code',
    );
    expect(
      resolveNotificationRoute('CONFIRMATION_CODE_REQUESTED', {
        'bidId': '../admin',
      }),
      isNot(contains('admin')),
    );
  });

  test('VITRINE_POSTER_APPROVED/REJECTED ouvrent « Ma vitrine »', () {
    for (final type in ['VITRINE_POSTER_APPROVED', 'VITRINE_POSTER_REJECTED']) {
      expect(resolveNotificationRoute(type, {}), '/profile/vitrine');
    }
    expect(isShellTabRoute('/profile/vitrine'), isFalse);
  });

  test('GP_PRO_APPROVED/REJECTED/REVOKED et TRAVELER_STATUS_CONFIRMATION '
      'ouvrent l\'écran GP Pro', () {
    for (final type in [
      'GP_PRO_APPROVED',
      'GP_PRO_REJECTED',
      'GP_PRO_REVOKED',
      'TRAVELER_STATUS_CONFIRMATION',
    ]) {
      expect(
        resolveNotificationRoute(type, {'route': 'profile/gp-pro'}),
        '/profile/gp-pro',
        reason: type,
      );
      expect(resolveNotificationRoute(type, {}), '/profile/gp-pro');
    }
    expect(isShellTabRoute('/profile/gp-pro'), isFalse);
  });

  test('TAX_INFO_REQUEST et TAX_STATEMENT ouvrent l\'écran Informations '
      'fiscales, avec ou sans payload', () {
    for (final type in ['TAX_INFO_REQUEST', 'TAX_STATEMENT']) {
      expect(
        resolveNotificationRoute(type, {}),
        '/profile/tax-info',
        reason: type,
      );
      expect(
        resolveNotificationRoute(type, {'route': '/profile/tax-info'}),
        '/profile/tax-info',
        reason: type,
      );
      // Aucun identifiant du payload ne s'invite dans la route.
      expect(
        resolveNotificationRoute(type, {'bidId': '../admin', 'year': '2026'}),
        '/profile/tax-info',
        reason: type,
      );
    }
    expect(isShellTabRoute('/profile/tax-info'), isFalse);
  });

  test('TAX_INFO_REQUEST « pays seul » : même écran, portée en paramètre', () {
    expect(
      resolveNotificationRoute('TAX_INFO_REQUEST', {
        'scope': 'RESIDENCE_COUNTRY',
        'route': '/profile/tax-info',
      }),
      '/profile/tax-info?scope=residence',
    );
    expect(
      resolveNotificationRoute('TAX_INFO_REQUEST', {'scope': 'TAX_INFO'}),
      '/profile/tax-info',
    );
    // Le récapitulatif annuel n'a pas de portée.
    expect(
      resolveNotificationRoute('TAX_STATEMENT', {'scope': 'RESIDENCE_COUNTRY'}),
      '/profile/tax-info',
    );
  });

  // Confirmation de remise ou de livraison à donner (yadony-back #809) : la
  // fiche du colis, comme le lien du back (`NotificationDeeplink`). La
  // fenêtre des confirmations s'ouvre d'elle-même par-dessus.
  group('resolveNotificationRoute — HANDOVER_CONFIRMATION_PENDING', () {
    const bid = '3fa85f64-5717-4562-b3fc-2c963f66afa6';

    test('resolveur_type_confirmation_ouvre_le_colis', () {
      expect(
        resolveNotificationRoute('HANDOVER_CONFIRMATION_PENDING', {
          'bidId': bid,
        }),
        '/bids/$bid',
      );
    });

    test('resolveur_type_confirmation_sans_uuid_rend_null', () {
      expect(
        resolveNotificationRoute('HANDOVER_CONFIRMATION_PENDING', {
          'bidId': '../admin',
        }),
        isNull,
      );
      expect(
        resolveNotificationRoute('HANDOVER_CONFIRMATION_PENDING', {}),
        isNull,
      );
    });
  });

  // Colis hors Yadony (lot 2 app) : la question de livraison ouvre l'écran du
  // trajet du voyageur, où il voit ses colis ; les mises à jour du colis
  // (expéditeur ou destinataire) ouvrent Mes colis.
  group('resolveNotificationRoute — colis hors Yadony', () {
    const trip = '3fa85f64-5717-4562-b3fc-2c963f66afa6';
    const parcel = '9b2c1d3e-5717-4562-b3fc-2c963f66afa7';

    test('question_de_livraison_ouvre_le_trajet', () {
      expect(
        resolveNotificationRoute('EXTERNAL_DELIVERY_QUESTION', {
          'announcementId': trip,
          'count': '2',
        }),
        '/announcements/$trip/trip',
      );
    });

    test('question_de_livraison_sans_uuid_valide_rend_null', () {
      expect(
        resolveNotificationRoute('EXTERNAL_DELIVERY_QUESTION', {
          'announcementId': '../admin',
        }),
        isNull,
      );
      expect(
        resolveNotificationRoute('EXTERNAL_DELIVERY_QUESTION', {}),
        isNull,
      );
    });

    for (final type in [
      'EXTERNAL_PARCEL_UPDATE',
      'EXTERNAL_PARCEL_RECIPIENT_UPDATE',
    ]) {
      test('${type}_ouvre_mes_colis', () {
        expect(
          resolveNotificationRoute(type, {
            'type': type,
            'externalParcelId': parcel,
            'step': 'ARRIVED',
          }),
          '/envois',
        );
      });

      test('${type}_sans_identifiant_valide_rend_null', () {
        expect(
          resolveNotificationRoute(type, {'externalParcelId': '../admin'}),
          isNull,
        );
        expect(resolveNotificationRoute(type, {}), isNull);
      });
    }
  });
  // Colis achat en ligne (yadony-back, lot 1) : neuf types, tous vers la fiche
  // du colis, comme le lien `yadony://bids/{bidId}` du back.
  group('resolveNotificationRoute — achat en ligne', () {
    const shoppingTypes = [
      'SHOPPING_FIRST_ORDER',
      'SHOPPING_RECEIVED',
      'SHOPPING_PROBLEM',
      'SHOPPING_DEFERRED',
      'SHOPPING_DEFERRED_TRAVELER',
      'SHOPPING_REMINDER',
      'SHOPPING_DEFERRAL_EXPIRED',
      'SHOPPING_DEFERRAL_EXPIRED_TRAVELER',
      'SHOPPING_STRAY_ARRIVAL',
    ];

    for (final type in shoppingTypes) {
      test('$type avec un bidId valide ouvre la fiche du colis', () {
        expect(
          resolveNotificationRoute(type, {'type': type, 'bidId': bidId}),
          '/bids/$bidId',
        );
      });

      test('$type sans bidId ou avec un bidId invalide : aucune route', () {
        expect(resolveNotificationRoute(type, {}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': '../admin'}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': 'bid-1'}), isNull);
        expect(resolveNotificationRoute(type, {'bidId': ''}), isNull);
      });
    }

    test('un type voisin non listé reste sans route', () {
      expect(
        resolveNotificationRoute('SHOPPING_UNKNOWN', {'bidId': bidId}),
        isNull,
      );
    });

    // Plus de 24 h sans accord : la demande du client, où il peut en choisir
    // un autre (back lot 4).
    test('SHOPPING_REPLY_OVERDUE ouvre la demande', () {
      expect(
        resolveNotificationRoute('SHOPPING_REPLY_OVERDUE', {'bidId': bidId}),
        '/bids/$bidId/negotiation',
      );
      for (final bad in [null, '', 'bid-1', '../admin']) {
        expect(
          resolveNotificationRoute('SHOPPING_REPLY_OVERDUE', {'bidId': ?bad}),
          isNull,
        );
      }
    });

    test(
      'mobile money d’un achat en ligne : sa discussion, avant et après',
      () {
        String? route(String type, [String? kind]) => resolveNotificationRoute(
          type,
          {'bidId': bidId, 'parcelKind': ?kind},
        );
        expect(
          route('MM_PAYMENT_PENDING', 'SHOPPING'),
          '/bids/$bidId/negotiation',
        );
        expect(
          route('MOBILE_MONEY_PAYMENT_CONFIRMED', 'SHOPPING'),
          '/bids/$bidId/negotiation',
        );
        // Colis ordinaire, ou voyageur : inchangé.
        expect(
          route('MM_PAYMENT_PENDING'),
          '/bids/$bidId/mobile-money/awaiting',
        );
        expect(route('MOBILE_MONEY_PAYMENT_CONFIRMED'), '/bids/$bidId');
      },
    );

    // Acceptation d'un achat en ligne : sa discussion, où l'adresse du voyageur
    // vient d'arriver, avec « Commander chez [marchand] ». Le back signale l'achat en ligne par `parcelKind`
    // dans les données de la push (même valeur que la fiche du colis).
    test('acceptation d’un achat en ligne : sa discussion', () {
      expect(
        resolveNotificationRoute('BID_ACCEPTED', {
          'type': 'BID_ACCEPTED',
          'bidId': bidId,
          'parcelKind': 'SHOPPING',
        }),
        '/bids/$bidId/negotiation',
      );
    });

    test('acceptation d’un achat en ligne, bidId invalide : aucune route', () {
      for (final bad in [null, '', 'bid-1', '../admin']) {
        expect(
          resolveNotificationRoute('BID_ACCEPTED', {
            'bidId': ?bad,
            'parcelKind': 'SHOPPING',
          }),
          isNull,
          reason: '$bad',
        );
      }
    });

    test(
      'acceptation sans parcelKind, ou d’un colis ordinaire : inchangée',
      () {
        for (final data in <Map<String, dynamic>>[
          {'bidId': bidId},
          {'bidId': bidId, 'parcelKind': 'STANDARD'},
          {'bidId': bidId, 'parcelKind': 42},
        ]) {
          expect(
            resolveNotificationRoute('BID_ACCEPTED', data),
            '/bids/$bidId',
            reason: '$data',
          );
        }
      },
    );

    test('parcelKind SHOPPING sur un autre type : sa route habituelle', () {
      expect(
        resolveNotificationRoute('SHOPPING_RECEIVED', {
          'bidId': bidId,
          'parcelKind': 'SHOPPING',
        }),
        '/bids/$bidId',
      );
      expect(
        resolveNotificationRoute('BID_SUPPLEMENT_REQUESTED', {
          'bidId': bidId,
          'parcelKind': 'SHOPPING',
        }),
        '/bids/$bidId?action=supplement',
      );
    });

    test('les colis ordinaires ne changent pas', () {
      expect(
        resolveNotificationRoute('BID_ACCEPTED', {'bidId': bidId}),
        '/bids/$bidId',
      );
      expect(
        resolveNotificationRoute('PARCEL_REFUSED', {'bidId': bidId}),
        '/bids/$bidId',
      );
      expect(resolveNotificationRoute('PROMO', {'bidId': bidId}), isNull);
    });
  });
}
