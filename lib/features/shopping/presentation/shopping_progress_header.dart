import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// En-tête d'étapes d'un achat en ligne vu par l'expéditeur : « Étape N sur
/// 6 », le titre de l'étape en clair, puis six segments (les étapes faites et
/// celle en cours sont pleines). Pour une personne peu à l'aise avec le
/// téléphone, il dit en un coup d'œil où elle en est et ce qui vient.
///
/// Placé en tête de la fiche du colis (`shoppingSenderProgress`) et sous la
/// barre de progression de la création (étape 1). Rien pour [step] hors de 1
/// à 6. Le lecteur d'écran lit la phrase entière, une seule fois.
class ShoppingProgressHeader extends StatelessWidget {
  const ShoppingProgressHeader({super.key, required this.step, this.title});

  /// Étape en cours, de 1 à [kShoppingSenderSteps].
  final int step;

  /// Titre affiché ; à défaut, celui de l'étape
  /// ([ShoppingSenderTitle.forStep]).
  final ShoppingSenderTitle? title;

  static String _text(
    AppLocalizations l,
    ShoppingSenderTitle title,
  ) => switch (title) {
    ShoppingSenderTitle.cart => l.shoppingProgressCart,
    ShoppingSenderTitle.travelerReplies => l.shoppingProgressTravelerReplies,
    ShoppingSenderTitle.travelerConfirms => l.shoppingProgressTravelerConfirms,
    ShoppingSenderTitle.payTransport => l.shoppingProgressPayTransport,
    ShoppingSenderTitle.orderAtStore => l.shoppingProgressOrderAtStore,
    ShoppingSenderTitle.orderSaved => l.shoppingProgressOrderSaved,
    ShoppingSenderTitle.problem => l.shoppingStampProblem,
    ShoppingSenderTitle.deferred => l.shoppingStampDeferred,
    ShoppingSenderTitle.received => l.shoppingProgressReceived,
    ShoppingSenderTitle.onTheWayToYou => l.shoppingProgressOnTheWay,
    ShoppingSenderTitle.onTheWayToRecipient =>
      l.shoppingProgressOnTheWayToRecipient,
  };

  @override
  Widget build(BuildContext context) {
    if (step < 1 || step > kShoppingSenderSteps) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final title = _text(l, this.title ?? ShoppingSenderTitle.forStep(step));
    return Semantics(
      container: true,
      label: l.shoppingProgressSemantics(step, kShoppingSenderSteps, title),
      excludeSemantics: true,
      child: Column(
        key: const Key('shopping-progress-header'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.shoppingProgressStep(step, kShoppingSenderSteps),
            style: tt.labelLarge?.copyWith(
              color: cs.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: DonySpacing.xxs),
          Text(
            title,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Row(
            spacing: DonySpacing.xs,
            children: [
              for (var i = 0; i < kShoppingSenderSteps; i++)
                Expanded(
                  child: Container(
                    key: Key('shopping-progress-segment-$i'),
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < step ? cs.primary : cs.outlineVariant,
                      borderRadius: BorderRadius.circular(DonyRadius.full),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
