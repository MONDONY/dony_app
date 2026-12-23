import 'package:dony/features/notifications/foreground_push_refresh.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une push reçue application ouverte rechargeait le fil de notifications et
/// les deux listes de l'onglet Activités, quel que soit son type.
void main() {
  group('ForegroundPushRefresh.forType', () {
    test('message de chat : rien, la messagerie a son propre compteur', () {
      final refresh = ForegroundPushRefresh.forType('NEW_MESSAGE');
      expect(refresh.notificationFeed, isFalse);
      expect(refresh.activityIndicators, isFalse);
    });

    test('message support : le fil (il y a une entrée), pas les colis', () {
      final refresh = ForegroundPushRefresh.forType('SUPPORT_MESSAGE');
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.activityIndicators, isFalse);
    });

    test('demande reçue : le fil et les listes de colis', () {
      final refresh = ForegroundPushRefresh.forType('BID_RECEIVED');
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.activityIndicators, isTrue);
    });

    test('messagerie coupée par un admin : le profil est relu', () {
      final refresh = ForegroundPushRefresh.forType('MESSAGING_MUTED');
      expect(refresh.profile, isTrue);
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.activityIndicators, isFalse);
      expect(ForegroundPushRefresh.forType('BID_RECEIVED').profile, isFalse);
    });

    test('rappel de la roue : push seule, rien à recharger', () {
      final refresh = ForegroundPushRefresh.forType('WHEEL_READY');
      expect(refresh.notificationFeed, isFalse);
      expect(refresh.activityIndicators, isFalse);
    });

    test('récompense de parrainage : le fil et l\'écran Parrainage', () {
      final refresh = ForegroundPushRefresh.forType(
        'REFERRAL_REWARD_AVAILABLE',
      );
      expect(refresh.referral, isTrue);
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.activityIndicators, isFalse);
      expect(ForegroundPushRefresh.forType('BID_RECEIVED').referral, isFalse);
    });

    for (final type in [
      'GP_PRO_APPROVED',
      'GP_PRO_REJECTED',
      'GP_PRO_REVOKED',
    ]) {
      test('$type : le profil est relu, pas les listes de colis', () {
        final refresh = ForegroundPushRefresh.forType(type);
        expect(refresh.profile, isTrue);
        expect(refresh.notificationFeed, isTrue);
        expect(refresh.activityIndicators, isFalse);
        expect(refresh.referral, isFalse);
      });
    }

    for (final type in [
      'EXTERNAL_PARCEL_UPDATE',
      'EXTERNAL_PARCEL_RECIPIENT_UPDATE',
    ]) {
      test('$type : le fil et Mes colis, pas les compteurs d\'activité', () {
        final refresh = ForegroundPushRefresh.forType(type);
        expect(refresh.notificationFeed, isTrue);
        expect(refresh.envois, isTrue);
        expect(refresh.activityIndicators, isFalse);
        expect(refresh.profile, isFalse);
        expect(refresh.referral, isFalse);
      });
    }

    test('question de livraison hors Yadony : le fil, la fenêtre se relit '
        'd\'elle-même', () {
      final refresh = ForegroundPushRefresh.forType(
        'EXTERNAL_DELIVERY_QUESTION',
      );
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.envois, isFalse);
    });

    test('les autres types ne relisent pas Mes colis', () {
      expect(ForegroundPushRefresh.forType('BID_RECEIVED').envois, isFalse);
      expect(ForegroundPushRefresh.forType(null).envois, isFalse);
    });

    test('type absent : tout, par prudence', () {
      final refresh = ForegroundPushRefresh.forType(null);
      expect(refresh.notificationFeed, isTrue);
      expect(refresh.activityIndicators, isTrue);
    });
  });

  test('VITRINE_POSTER_* : Ma vitrine se relit, l activité non', () {
    for (final type in ['VITRINE_POSTER_APPROVED', 'VITRINE_POSTER_REJECTED']) {
      final refresh = ForegroundPushRefresh.forType(type);
      expect(refresh.vitrine, isTrue, reason: type);
      expect(refresh.activityIndicators, isFalse, reason: type);
      expect(refresh.notificationFeed, isTrue, reason: type);
    }
    expect(ForegroundPushRefresh.forType('BID_RECEIVED').vitrine, isFalse);
  });
}
