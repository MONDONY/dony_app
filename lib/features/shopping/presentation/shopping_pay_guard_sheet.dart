import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingReserveLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille « Attendez avant de payer » : la page de paiement d'un marchand
/// s'affiche alors qu'aucun voyageur n'a encore donné son adresse. Un achat
/// payé là n'aurait nulle part où être livré.
///
/// Elle prévient, elle ne bloque pas : « Payer sans Yadony » laisse la
/// personne sur la page. Masquée du replay comme le site du marchand.
abstract final class ShoppingPayGuardSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/pay-guard';

  /// [hasItems] : des articles de cette boutique sont déjà dans la liste, le
  /// bouton principal cherche un voyageur ; sinon il invite à faire la
  /// liste. Rend `null` quand la feuille est fermée au geste.
  static Future<ShoppingPayGuardChoice?> show(
    BuildContext context, {
    required bool hasItems,
  }) {
    final l = context.l10n;
    return DonyBottomSheet.show<ShoppingPayGuardChoice>(
      context,
      analyticsName: analyticsName,
      maskReplay: true,
      stickyBottom: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DonyButton(
              key: const Key('shopping-pay-guard-main'),
              label: hasItems
                  ? shoppingReserveLabel(l)
                  : l.shoppingPayGuardMakeList,
              iconAsset: hasItems ? 'plane' : 'list',
              onPressed: () => Navigator.of(ctx).pop(
                hasItems
                    ? ShoppingPayGuardChoice.findTraveler
                    : ShoppingPayGuardChoice.makeList,
              ),
            ),
            const SizedBox(height: DonySpacing.xs),
            DonyButton(
              key: const Key('shopping-pay-guard-pay'),
              label: l.shoppingPayGuardPay,
              variant: DonyButtonVariant.ghost,
              onPressed: () =>
                  Navigator.of(ctx).pop(ShoppingPayGuardChoice.payAnyway),
            ),
          ],
        ),
      ),
      child: const _PayGuardContent(),
    );
  }
}

class _PayGuardContent extends StatelessWidget {
  const _PayGuardContent();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final steps = [
      l.shoppingPayGuardStep1,
      l.shoppingPayGuardStep2,
      l.shoppingPayGuardStep3,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                shape: BoxShape.circle,
              ),
              child: DonyIcon(
                'hourglass',
                size: 26,
                color: cs.onTertiaryContainer,
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.base),
          Semantics(
            header: true,
            child: Text(l.shoppingPayGuardTitle, style: tt.headlineLarge),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.shoppingPayGuardBody,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.base),
          for (final (i, text) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: DonySpacing.md),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        textScaler: TextScaler.noScaling,
                        style: tt.labelLarge?.copyWith(color: cs.onPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(child: Text(text, style: tt.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
