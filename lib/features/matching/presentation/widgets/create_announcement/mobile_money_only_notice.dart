import 'package:dony/features/matching/presentation/widgets/create_announcement/payment_setup_notice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Trajet qui n'accepte que le mobile money : dit au voyageur quels
/// expéditeurs il écarte et propose d'accepter aussi les espèces.
/// N'empêche jamais de publier.
class MobileMoneyOnlyNotice extends StatelessWidget {
  const MobileMoneyOnlyNotice({super.key, required this.onAcceptCash});

  final VoidCallback onAcceptCash;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PaymentSetupNotice(
      key: const Key('mobile-money-only-notice'),
      message: l.tripPublishMobileMoneyOnlyNotice,
      ctaLabel: l.tripPublishMobileMoneyOnlyAcceptCash,
      ctaKey: const Key('mobile-money-only-accept-cash'),
      onCtaTap: onAcceptCash,
    );
  }
}
