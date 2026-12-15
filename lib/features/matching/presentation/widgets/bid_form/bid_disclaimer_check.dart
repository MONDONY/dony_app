import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Case de non-responsabilité d'une demande : l'encart douane
/// ([CustomsNoticeCard]) et sa case, version « grande valeur » au-delà de
/// 500 € ([highValue]). Même encart que l'écran 3 du formulaire « Faire une
/// demande » ; la case cochée part en `customsRiskAcknowledged` (exigée par
/// le back au-delà de 500 €, enregistrée en dessous).
class BidDisclaimerCheck extends StatelessWidget {
  const BidDisclaimerCheck({
    super.key,
    required this.accepted,
    required this.currency,
    required this.highValue,
    this.active = false,
    this.attempt = 0,
    this.scrollTarget = false,
  });

  /// Case cochée, possédée par l'écran.
  final ValueNotifier<bool> accepted;
  final SupportedCurrency currency;
  final bool highValue;

  /// Cadre orange « case à cocher ».
  final bool active;
  final int attempt;
  final bool scrollTarget;

  @override
  Widget build(BuildContext context) => MissingFieldFrame(
    active: active,
    message: context.l10n.customsAcceptRequiredError,
    attempt: attempt,
    scrollTarget: scrollTarget,
    radius: BorderRadius.circular(DonyRadius.card),
    child: ValueListenableBuilder<bool>(
      valueListenable: accepted,
      builder: (context, value, _) => CustomsNoticeCard(
        highValue: highValue,
        currency: currency,
        accepted: value,
        onChanged: (v) => accepted.value = v,
      ),
    ),
  );
}
