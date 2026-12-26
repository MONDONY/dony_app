import 'package:dony/features/referral/data/models/referee.dart';
import 'package:dony/features/referral/data/models/referral_info.dart';

/// Conditions de la récompense proposée pour un filleul, telles que la
/// feuille de choix les annonce.
///
/// Les conditions figées du filleul (`offered*`) priment : le barème a pu
/// changer depuis le premier envoi livré, la personne choisit ce qui lui a
/// été promis. Sans valeur figée, le barème courant ; sans barème (ancien
/// back), les valeurs d'aujourd'hui.
class RewardOffer {
  const RewardOffer({
    required this.feePercent,
    required this.discountPercent,
    required this.walletAmount,
    required this.walletCurrency,
    required this.validityMonths,
  });

  factory RewardOffer.of(Referee referee, ReferralInfo info) {
    // Une ligne figée porte toujours `offeredDiscountPercent` : son mode est
    // celui du gel, même si le barème courant a changé de mode depuis.
    final frozen =
        referee.offeredDiscountPercent != null ||
        referee.offeredFeeDiscountPercent != null;
    return RewardOffer(
      feePercent: frozen
          ? referee.offeredFeeDiscountPercent
          : info.rewardFeeDiscountPercent,
      discountPercent:
          referee.offeredDiscountPercent ?? info.effectiveRewardDiscountPercent,
      walletAmount:
          referee.offeredWalletAmount ?? info.effectiveRewardWalletAmount,
      walletCurrency: info.effectiveRewardWalletCurrency,
      validityMonths:
          referee.offeredValidityMonths ?? info.effectiveCodeValidityMonths,
    );
  }

  /// Part des frais Yadony offerte, `null` en mode prix.
  final int? feePercent;

  /// Remise en pourcentage du prix (mode prix, ou équivalent indicatif).
  final int discountPercent;
  final double walletAmount;
  final String walletCurrency;
  final int validityMonths;

  bool get discountsFees => feePercent != null;
}
