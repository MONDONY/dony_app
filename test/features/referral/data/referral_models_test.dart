import 'package:dony/features/referral/data/models/referee.dart';
import 'package:dony/features/referral/data/models/referral_info.dart';
import 'package:dony/features/referral/data/models/reward_offer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReferralInfo.fromJson', () {
    const legacyJson = <String, dynamic>{
      'code': 'ABOU1890',
      'shareUrl': 'https://yadony.com/r/ABOU1890',
      'totalInvited': 4,
      'signedUp': 3,
      'rewarded': 2,
      'hasBeenReferred': false,
      'activeVoucherCount': 1,
      'voucherFactor': 0.5,
      'nextVoucherExpiresAt': '2027-01-15T00:00:00Z',
    };

    test('ancien contrat : champs nouveaux absents, replis 5 € / 5 %', () {
      final info = ReferralInfo.fromJson(legacyJson);

      expect(info.firstDelivery, isNull);
      expect(info.pendingRewardCount, isNull);
      expect(info.firstDeliveryCount, 2, reason: 'repli sur rewarded');
      expect(info.effectiveRewardWalletAmount, 5.0);
      expect(info.effectiveRewardWalletCurrency, 'EUR');
      expect(info.effectiveRewardDiscountPercent, 5);
      expect(info.voucherPercentOff, 50);
    });

    test('nouveau contrat : champs lus', () {
      final info = ReferralInfo.fromJson({
        ...legacyJson,
        'firstDelivery': 3,
        'pendingRewardCount': 1,
        'rewardWalletAmount': 7.5,
        'rewardWalletCurrency': 'XOF',
        'rewardDiscountPercent': 10,
      });

      expect(info.firstDeliveryCount, 3);
      expect(info.pendingRewardCount, 1);
      expect(info.effectiveRewardWalletAmount, 7.5);
      expect(info.effectiveRewardWalletCurrency, 'XOF');
      expect(info.effectiveRewardDiscountPercent, 10);
    });
  });

  group('ReferralInfo : remise sur les frais', () {
    const base = <String, dynamic>{
      'code': 'JEAN1234',
      'shareUrl': 'https://yadony.com/r/JEAN1234',
    };

    test('sans les champs frais : mode prix, affichage actuel conservé', () {
      final info = ReferralInfo.fromJson(base);

      expect(info.discountsFees, isFalse);
      expect(info.rewardFeeDiscountPercent, isNull);
      expect(info.welcomeFeeDiscountPercent, isNull);
      expect(info.welcomeDiscountPercent, isNull);
      expect(info.maxRewardedReferees, isNull);
      expect(info.codeValidityMonths, isNull);
      expect(info.effectiveCodeValidityMonths, 6);
      expect(info.hasWelcomeOffer, isFalse);
    });

    test('avec rewardFeeDiscountPercent 80 : mode frais', () {
      final info = ReferralInfo.fromJson({
        ...base,
        'rewardDiscountPercent': 3,
        'rewardFeeDiscountPercent': 80,
        'welcomeFeeDiscountPercent': 100,
        'welcomeDiscountPercent': 4,
        'maxRewardedReferees': 50,
        'codeValidityMonths': 3,
      });

      expect(info.discountsFees, isTrue);
      expect(info.rewardFeeDiscountPercent, 80);
      expect(info.welcomeFeeDiscountPercent, 100);
      expect(info.welcomeDiscountPercent, 4);
      expect(info.maxRewardedReferees, 50);
      expect(info.effectiveCodeValidityMonths, 3);
      expect(info.hasWelcomeOffer, isTrue);
    });

    test('mode prix avec bienvenue : l offre du filleul est connue', () {
      final info = ReferralInfo.fromJson({
        ...base,
        'welcomeDiscountPercent': 5,
      });

      expect(info.discountsFees, isFalse);
      expect(info.hasWelcomeOffer, isTrue);
    });
  });

  group('Referee.fromJson', () {
    test('filleul complet avec code de réduction', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-1',
        'displayName': 'Awa D.',
        'signedUpAt': '2026-10-02T10:00:00Z',
        'status': 'REWARDED',
        'rewardStatus': 'CHOSEN',
        'rewardChoice': 'DISCOUNT_CODE',
        'rewardAvailableAt': '2026-10-10T10:00:00Z',
        'rewardChosenAt': '2026-10-11T10:00:00Z',
        'walletAmount': null,
        'walletCurrency': null,
        'discountCode': {
          'code': 'MERCI-ABOU-7K2F',
          'percent': 5,
          'expiresAt': '2027-04-14T00:00:00Z',
          'used': false,
          'expired': false,
        },
      });

      expect(referee.invitationId, 'inv-1');
      expect(referee.displayName, 'Awa D.');
      expect(referee.initials, 'AD');
      expect(referee.status, RefereeStatus.rewarded);
      expect(referee.rewardStatus, RewardStatus.chosen);
      expect(referee.rewardChoice, RewardChoice.discountCode);
      expect(referee.discountCode?.code, 'MERCI-ABOU-7K2F');
      expect(referee.discountCode?.percent, 5);
      expect(referee.discountCode?.expiresAt, DateTime.utc(2027, 4, 14));
      expect(referee.earnedWalletAmount, 0);
    });

    test('crédit wallet choisi : montant compté dans les gains', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-2',
        'status': 'REWARDED',
        'rewardStatus': 'CHOSEN',
        'rewardChoice': 'WALLET_CREDIT',
        'walletAmount': 5.00,
        'walletCurrency': 'EUR',
      });

      expect(referee.earnedWalletAmount, 5.0);
      expect(referee.walletCurrency, 'EUR');
    });

    test('valeurs inconnues ou absentes : replis sans planter', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-3',
        'displayName': '   ',
        'status': 'SOMETHING_NEW',
        'rewardStatus': 'WHATEVER',
        'rewardChoice': 'UNKNOWN',
        'discountCode': {'code': ''},
      });

      expect(referee.displayName, isNull);
      expect(referee.initials, isNull);
      expect(referee.status, RefereeStatus.signedUp);
      expect(referee.rewardStatus, RewardStatus.none);
      expect(referee.rewardChoice, isNull);
      expect(referee.discountCode, isNull);
      expect(referee.signedUpAt, isNull);
      expect(referee.isRewardAvailable, isFalse);
    });

    test('ligne figée en mode frais : valeurs offertes lues', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-5',
        'status': 'FIRST_DELIVERY',
        'rewardStatus': 'AVAILABLE',
        'offeredFeeDiscountPercent': 80,
        'offeredWalletAmount': 5.00,
        'capped': false,
        'offeredDiscountPercent': 3,
        'offeredValidityMonths': 6,
      });

      expect(referee.offeredFeeDiscountPercent, 80);
      expect(referee.offeredWalletAmount, 5.0);
      expect(referee.offeredDiscountPercent, 3);
      expect(referee.offeredValidityMonths, 6);
      expect(referee.capped, isFalse);
      expect(referee.isCapped, isFalse);
    });

    test('ancien back : aucune valeur offerte, capped faux', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-6',
        'status': 'FIRST_DELIVERY',
        'rewardStatus': 'AVAILABLE',
      });

      expect(referee.offeredFeeDiscountPercent, isNull);
      expect(referee.offeredWalletAmount, isNull);
      expect(referee.offeredDiscountPercent, isNull);
      expect(referee.offeredValidityMonths, isNull);
      expect(referee.capped, isFalse);
    });

    test('plafond atteint : FIRST_DELIVERY, NONE et capped', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-7',
        'status': 'FIRST_DELIVERY',
        'rewardStatus': 'NONE',
        'capped': true,
      });

      expect(referee.capped, isTrue);
      expect(referee.isCapped, isTrue);
      expect(referee.isRewardAvailable, isFalse);
    });

    test('capped sans FIRST_DELIVERY + NONE n est pas un plafond', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-8',
        'status': 'REWARDED',
        'rewardStatus': 'CHOSEN',
        'capped': true,
      });

      expect(referee.isCapped, isFalse);
    });

    test('code obtenu en remise sur les frais : feePercent lu', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-9',
        'status': 'REWARDED',
        'rewardStatus': 'CHOSEN',
        'rewardChoice': 'DISCOUNT_CODE',
        'discountCode': {'code': 'MERCI-X', 'percent': 3, 'feePercent': 80},
      });

      expect(referee.discountCode?.feePercent, 80);
      expect(referee.discountCode?.percent, 3);
    });

    test('code sans feePercent : ancien affichage', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-10',
        'rewardChoice': 'DISCOUNT_CODE',
        'discountCode': {'code': 'MERCI-Y', 'percent': 5},
      });

      expect(referee.discountCode?.feePercent, isNull);
    });

    test('récompense disponible', () {
      final referee = Referee.fromJson({
        'invitationId': 'inv-4',
        'status': 'FIRST_DELIVERY',
        'rewardStatus': 'AVAILABLE',
      });
      expect(referee.isRewardAvailable, isTrue);
      expect(referee.status, RefereeStatus.firstDelivery);
    });
  });

  test('RefereePage.fromJson lit la page et ignore les entrées invalides', () {
    final page = RefereePage.fromJson({
      'content': [
        {'invitationId': 'a', 'status': 'SIGNED_UP'},
        'garbage',
      ],
      'page': 1,
      'size': 20,
      'totalElements': 21,
      'totalPages': 2,
      'last': true,
    });

    expect(page.content, hasLength(1));
    expect(page.page, 1);
    expect(page.last, isTrue);
    expect(page.totalElements, 21);
  });

  test('RewardChoice : valeurs échangées avec le back', () {
    expect(RewardChoice.walletCredit.wire, 'WALLET_CREDIT');
    expect(RewardChoice.discountCode.wire, 'DISCOUNT_CODE');
    expect(
      RewardChoice.fromWire('COMMISSION_VOUCHER'),
      RewardChoice.commissionVoucher,
    );
    expect(RewardChoice.fromWire(null), isNull);
  });

  group('RewardOffer.of', () {
    const priceInfo = ReferralInfo(
      code: 'A',
      shareUrl: 'u',
      totalInvited: 0,
      signedUp: 0,
      rewarded: 0,
      hasBeenReferred: false,
      activeVoucherCount: 0,
      rewardWalletAmount: 7,
      rewardWalletCurrency: 'EUR',
      rewardDiscountPercent: 10,
      codeValidityMonths: 2,
    );
    const feeInfo = ReferralInfo(
      code: 'A',
      shareUrl: 'u',
      totalInvited: 0,
      signedUp: 0,
      rewarded: 0,
      hasBeenReferred: false,
      activeVoucherCount: 0,
      rewardWalletAmount: 7,
      rewardWalletCurrency: 'EUR',
      rewardDiscountPercent: 3,
      rewardFeeDiscountPercent: 60,
      codeValidityMonths: 2,
    );
    const frozenFee = Referee(
      invitationId: 'i',
      status: RefereeStatus.firstDelivery,
      rewardStatus: RewardStatus.available,
      offeredFeeDiscountPercent: 80,
      offeredWalletAmount: 5,
      offeredDiscountPercent: 3,
      offeredValidityMonths: 6,
    );
    const frozenPrice = Referee(
      invitationId: 'i',
      status: RefereeStatus.firstDelivery,
      rewardStatus: RewardStatus.available,
      offeredWalletAmount: 5,
      offeredDiscountPercent: 5,
      offeredValidityMonths: 6,
    );
    const bare = Referee(
      invitationId: 'i',
      status: RefereeStatus.firstDelivery,
      rewardStatus: RewardStatus.available,
    );

    test('conditions figées du filleul avant le barème courant', () {
      final offer = RewardOffer.of(frozenFee, feeInfo);

      expect(offer.feePercent, 80);
      expect(offer.discountsFees, isTrue);
      expect(offer.discountPercent, 3);
      expect(offer.walletAmount, 5);
      expect(offer.walletCurrency, 'EUR');
      expect(offer.validityMonths, 6);
    });

    test(
      'figé en mode prix : reste en mode prix malgré un barème en frais',
      () {
        final offer = RewardOffer.of(frozenPrice, feeInfo);

        expect(offer.discountsFees, isFalse);
        expect(offer.discountPercent, 5);
        expect(offer.validityMonths, 6);
      },
    );

    test('rien de figé : barème courant', () {
      final fee = RewardOffer.of(bare, feeInfo);
      expect(fee.feePercent, 60);
      expect(fee.discountPercent, 3);
      expect(fee.walletAmount, 7);
      expect(fee.validityMonths, 2);

      final price = RewardOffer.of(bare, priceInfo);
      expect(price.discountsFees, isFalse);
      expect(price.discountPercent, 10);
    });

    test('ni figé ni barème : valeurs d aujourd hui', () {
      const old = ReferralInfo(
        code: 'A',
        shareUrl: 'u',
        totalInvited: 0,
        signedUp: 0,
        rewarded: 0,
        hasBeenReferred: false,
        activeVoucherCount: 0,
      );
      final offer = RewardOffer.of(bare, old);

      expect(offer.discountsFees, isFalse);
      expect(offer.discountPercent, 5);
      expect(offer.walletAmount, 5);
      expect(offer.walletCurrency, 'EUR');
      expect(offer.validityMonths, 6);
    });
  });
}
