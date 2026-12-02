import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

const _kAccentBorder = 3.0;

/// Encart douane partagé (formulaire de demande, assistant d'envoi, vues du
/// voyageur) : rappel des objets interdits et, pour un colis de plus de 500 €,
/// avertissement de saisie douanière avec case d'acceptation.
///
/// Même habillage que l'ancien encart du formulaire de demande : fond
/// `secondaryContainer`, bordure gauche, icône `triangle-alert`.
class CustomsNoticeCard extends StatelessWidget {
  const CustomsNoticeCard({
    super.key,
    required this.highValue,
    required this.currency,
    required this.accepted,
    required this.onChanged,
    this.showError = false,
  });

  /// Colis de grande valeur : version longue et libellé d'acceptation dédié.
  final bool highValue;

  /// Devise dans laquelle le seuil est montré à l'utilisateur.
  final SupportedCurrency currency;
  final bool accepted;
  final ValueChanged<bool> onChanged;

  /// Colore la case en rouge et affiche le message « Cochez la case ».
  final bool showError;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final bodyStyle = tt.bodySmall?.copyWith(
      color: cs.onSecondaryContainer,
      height: 1.5,
    );
    return Container(
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: const BorderRadius.all(Radius.circular(DonyRadius.card)),
        border: Border(
          left: BorderSide(color: cs.secondary, width: _kAccentBorder),
        ),
      ),
      padding: const EdgeInsets.all(DonySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonyIcon('triangle-alert', size: 20, color: cs.secondary),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.bidCreateDisclaimerTitle,
                      style: tt.titleMedium?.copyWith(
                        color: cs.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    if (highValue) ...[
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${l.customsHighValueLead} ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: l.customsHighValueBody(
                                customsThresholdLabel(currency, l10n: l),
                              ),
                            ),
                          ],
                        ),
                        style: bodyStyle,
                      ),
                      const SizedBox(height: DonySpacing.sm),
                    ],
                    Text(l.bidCreateDisclaimerBody, style: bodyStyle),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!accepted),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: accepted,
                  isError: showError && !accepted,
                  onChanged: (v) => onChanged(v ?? false),
                  activeColor: cs.secondary,
                  side: showError && !accepted
                      ? BorderSide(color: cs.error, width: 2)
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                const SizedBox(width: DonySpacing.xs),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: DonySpacing.xs),
                    child: Text(
                      highValue
                          ? l.customsHighValueAcceptLabel
                          : l.bidCreateDisclaimerAcceptLabel,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showError && !accepted)
            Padding(
              padding: const EdgeInsets.only(top: DonySpacing.xs),
              child: Text(
                l.customsAcceptRequiredError,
                style: tt.bodySmall?.copyWith(color: cs.error),
              ),
            ),
        ],
      ),
    );
  }
}
