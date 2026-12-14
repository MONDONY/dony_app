import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille d'aide du site d'un marchand : « Votre carte a été refusée par le
/// marchand ? ».
///
/// Le paiement se fait chez le marchand, Yadony ne voit pas la carte : la
/// feuille donne les trois gestes qui règlent le plus souvent un refus
/// (autre carte, paiements en ligne et internationaux à activer dans l'appli
/// de la banque, plafond), puis rappelle que le transport déjà payé reste
/// remboursable en annulant avant la réception du colis.
///
/// Le bouton « Compris » est dans le pied collant. Masquée du replay (le
/// site du marchand l'est déjà, la feuille suit la même règle).
abstract final class ShoppingCardRefusedSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/card-refused';

  static Future<void> show(BuildContext context) {
    final l = context.l10n;
    return DonyBottomSheet.show<void>(
      context,
      title: l.shoppingCardRefusedTitle,
      subtitle: l.shoppingCardRefusedIntro,
      analyticsName: analyticsName,
      maskReplay: true,
      stickyBottom: Builder(
        builder: (ctx) => DonyButton(
          key: const Key('shopping-card-refused-ok'),
          label: l.shoppingCardRefusedOk,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
      child: const ShoppingCardRefusedContent(),
    );
  }
}

/// Contenu de la feuille « carte refusée » : les conseils, puis le rappel
/// sur le transport. Sans bouton (il est dans le pied collant).
class ShoppingCardRefusedContent extends StatelessWidget {
  const ShoppingCardRefusedContent({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final tips = [
      ('credit-card', l.shoppingCardRefusedOtherCard),
      ('smartphone', l.shoppingCardRefusedBankApp),
      ('wallet', l.shoppingCardRefusedLimit),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, text) in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: DonySpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: DonyIconContainer(
                      iconAsset: icon,
                      size: DonyIconContainerSize.sm,
                      backgroundColor: cs.primary.withValues(alpha: 0.12),
                      iconColor: cs.primary,
                    ),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: DonySpacing.xs),
                      child: Text(
                        text,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: DonySpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.md,
              vertical: DonySpacing.sm,
            ),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(DonyRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: DonyIcon('shield-check', size: 16, color: cs.primary),
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    l.shoppingCardRefusedTransport,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
