import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart'
    show kWeightStep, snapWeight;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Poids estimé d'une demande, en kilos : « − » et « + » par pas de
/// [kWeightStep] (même pas que l'écran 1 du formulaire « Faire une
/// demande »), bornés à [maxKg] (place restante du voyageur).
///
/// Version compacte, sans saisie au clavier ni grille d'articles : le gros
/// chiffre de l'écran 1 du formulaire vit avec la grille et le prix de cet
/// écran, il n'en est pas extrait. Aucun état métier : le poids vit dans
/// [weight], possédé par l'écran.
class BidWeightField extends StatelessWidget {
  const BidWeightField({
    super.key,
    required this.weight,
    required this.maxKg,
    required this.label,
  });

  final ValueNotifier<double> weight;

  /// Poids maximum du « + » (place restante, `double.infinity` pour un
  /// kilo libre).
  final double maxKg;

  /// Libellé de la carte (« Poids estimé »).
  final String label;

  void _set(double kg) {
    final snapped = snapWeight(kg);
    // Place restante sous le pas : elle seule peut être réservée.
    final low = maxKg < kWeightStep ? maxKg : kWeightStep;
    weight.value = snapped.clamp(low, maxKg).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return BidFormCard(
      padding: const EdgeInsets.all(DonySpacing.base),
      child: ValueListenableBuilder<double>(
        valueListenable: weight,
        builder: (context, kg, _) => Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            RoundStepButton(
              key: const Key('bid-weight-decrement'),
              iconAsset: 'minus',
              semanticLabel: l.bidWizardWeightLess,
              filled: false,
              onPressed: kg > kWeightStep ? () => _set(kg - kWeightStep) : null,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 72),
              child: Text(
                formatWeightKg(l, kg),
                key: const Key('bid-weight-value'),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            RoundStepButton(
              key: const Key('bid-weight-increment'),
              iconAsset: 'plus',
              semanticLabel: l.bidWizardWeightMore,
              filled: true,
              onPressed: kg + kWeightStep <= maxKg
                  ? () => _set(kg + kWeightStep)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
