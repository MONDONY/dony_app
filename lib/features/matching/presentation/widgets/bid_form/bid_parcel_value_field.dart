import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Valeur estimée du colis, dans la devise du trajet : [ParcelValueField]
/// compact dans une carte blanche, avec son cadre orange. Même champ que
/// l'écran 3 du formulaire « Faire une demande ».
///
/// Le contrôleur et le focus viennent de l'écran, qui lit la valeur
/// (`readParcelValue`) et calcule [highValue] (plus de 500 € une fois
/// converti).
class BidParcelValueField extends StatelessWidget {
  const BidParcelValueField({
    super.key,
    required this.controller,
    required this.currency,
    required this.highValue,
    this.focusNode,
    this.active = false,
    this.attempt = 0,
    this.scrollTarget = false,
    this.onFocusLost,
    this.fieldKey = const Key('recipient-step-value-field'),
    this.verticalPadding = 0,
  });

  final TextEditingController controller;
  final SupportedCurrency currency;
  final bool highValue;
  final FocusNode? focusNode;

  /// Cadre orange « valeur manquante ».
  final bool active;
  final int attempt;
  final bool scrollTarget;
  final VoidCallback? onFocusLost;
  final Key fieldKey;

  /// Air au-dessus et au-dessous de la ligne : nulle dans « Faire une demande »,
  /// dont l'encart douane doit tenir sans défiler.
  final double verticalPadding;

  @override
  Widget build(BuildContext context) => MissingFieldFrame(
    active: active,
    message: context.l10n.bidWizardMissingValue,
    attempt: attempt,
    scrollTarget: scrollTarget,
    focusNode: focusNode,
    radius: BorderRadius.circular(DonyRadius.card),
    child: BidFormCard(
      padding: EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: verticalPadding,
      ),
      child: ParcelValueField(
        compact: true,
        fieldKey: fieldKey,
        focusNode: focusNode,
        controller: controller,
        currency: currency,
        highValue: highValue,
        // Le cadre orange dit déjà ce qui manque.
        showRequiredError: false,
        onFocusLost: onFocusLost ?? () {},
      ),
    ),
  );
}
