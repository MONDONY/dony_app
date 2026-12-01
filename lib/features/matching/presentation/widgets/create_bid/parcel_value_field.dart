import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Champ « Valeur estimée du colis » du formulaire de demande de kilos.
///
/// Montant dans la devise du trajet, son unité en suffixe. Sous le champ :
/// l'aide habituelle, l'aide ambre « Colis de grande valeur, voir ci-dessous »
/// au-dessus de 500 €, ou l'erreur « Indiquez la valeur » une fois le champ
/// quitté sans montant lisible. Sans état : le contrôleur et les drapeaux
/// vivent dans le `State` de l'écran.
class ParcelValueField extends StatelessWidget {
  const ParcelValueField({
    super.key,
    required this.controller,
    required this.currency,
    required this.highValue,
    required this.showRequiredError,
    required this.onFocusLost,
  });

  final TextEditingController controller;

  /// Devise du trajet : la valeur s'exprime dans cette devise, sans conversion.
  final SupportedCurrency currency;

  /// Colis de plus de 500 € : aide ambre à la place de l'aide habituelle.
  final bool highValue;

  /// Montant vide ou illisible alors que le champ a été quitté.
  final bool showRequiredError;

  /// Le champ perd le focus : l'écran peut alors afficher l'erreur.
  final VoidCallback onFocusLost;

  /// Chiffres, espaces (y compris insécables), virgule et point. C'est la
  /// lecture (`parseParcelValue`) qui décide si le montant est lisible :
  /// « 1.200,50 » se tape, puis se signale comme illisible.
  static final _allowedChars = FilteringTextInputFormatter.allow(
    RegExp('[0-9 ,.  ]'),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final helperColor = highValue ? cs.warning : cs.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Focus(
          onFocusChange: (focused) {
            if (!focused) onFocusLost();
          },
          child: DonyTextField(
            key: const Key('bid-parcel-value-field'),
            controller: controller,
            label: l.parcelValueLabel,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_allowedChars],
            textInputAction: TextInputAction.done,
            errorText: showRequiredError ? l.parcelValueRequired : null,
            errorMaxLines: 2,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: DonySpacing.base),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  currency.symbol,
                  style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
        // L'erreur du champ remplace l'aide : jamais deux lignes sous le champ.
        if (!showRequiredError) ...[
          const SizedBox(height: DonySpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (highValue) ...[
                  DonyIcon('triangle-alert', size: 14, color: helperColor),
                  const SizedBox(width: DonySpacing.xs),
                ],
                Expanded(
                  child: Text(
                    highValue ? l.parcelValueHighHint : l.parcelValueHint,
                    style: tt.bodySmall?.copyWith(
                      color: helperColor,
                      fontWeight: highValue ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
