import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille d'aide « ? » du site d'un marchand : « Acheter avec Yadony ».
///
/// D'abord le parcours : « Avant de payer, trouvez un voyageur » (rien n'est
/// payé tant qu'un voyageur n'a pas accepté), le rappel de paiement (la
/// carte va chez le marchand, pas chez Yadony) et le panier du marchand, qui
/// reste utilisable pour payer après l'accord du voyageur. Puis « Votre
/// carte a été refusée par le marchand ? » : les trois gestes qui règlent le
/// plus souvent un refus (autre carte, paiements en ligne et internationaux
/// à activer dans l'appli de la banque, plafond), puis le transport déjà
/// payé, remboursable en annulant avant la réception du colis.
///
/// Le bouton « Compris » est dans le pied collant, suivi d'« Ouvrir dans le
/// navigateur » quand l'appelant le permet : là où l'on arrive quand la carte
/// est refusée ou que la page de la banque ne s'affiche pas. Une note dit ce
/// qui ne suit pas (le panier) et où reste l'adresse. Masquée du replay (le
/// site du marchand l'est déjà, la feuille suit la même règle).
abstract final class ShoppingCardRefusedSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/card-refused';

  /// [merchantName] : nom de la boutique du site (« Zara ») pour le rappel ;
  /// nul pour un autre site (rappel générique). [onOpenInBrowser] : ouvre la
  /// page dans le navigateur du téléphone, une fois la feuille fermée ; nul :
  /// ni bouton, ni note.
  static Future<void> show(
    BuildContext context, {
    String? merchantName,
    VoidCallback? onOpenInBrowser,
  }) {
    final l = context.l10n;
    return DonyBottomSheet.show<void>(
      context,
      title: l.shoppingSiteHelpTitle,
      analyticsName: analyticsName,
      maskReplay: true,
      stickyBottom: Builder(
        builder: (ctx) {
          final ok = DonyButton(
            key: const Key('shopping-card-refused-ok'),
            label: l.shoppingCardRefusedOk,
            onPressed: () => Navigator.of(ctx).pop(),
          );
          if (onOpenInBrowser == null) return ok;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ok,
              const SizedBox(height: DonySpacing.sm),
              DonyButton(
                key: const Key('shopping-card-refused-browser'),
                label: l.shoppingSiteOpenInBrowser,
                iconAsset: 'external-link',
                variant: DonyButtonVariant.secondary,
                onPressed: () {
                  // Un second appui pendant la fermeture quitterait le site.
                  if (!(ModalRoute.of(ctx)?.isCurrent ?? false)) return;
                  Navigator.of(ctx).pop();
                  onOpenInBrowser();
                },
              ),
            ],
          );
        },
      ),
      child: ShoppingCardRefusedContent(
        merchantName: merchantName,
        withBrowser: onOpenInBrowser != null,
      ),
    );
  }
}

/// Contenu de la feuille d'aide : le parcours d'achat, puis les conseils de
/// la carte refusée et le rappel sur le transport. Sans bouton (il est dans
/// le pied collant).
class ShoppingCardRefusedContent extends StatelessWidget {
  const ShoppingCardRefusedContent({
    super.key,
    this.merchantName,
    this.withBrowser = false,
  });

  /// Nom de la boutique du site, nul pour un autre site.
  final String? merchantName;

  /// Le pied propose « Ouvrir dans le navigateur » : la note qui le
  /// concerne s'affiche.
  final bool withBrowser;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final merchant = merchantName;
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
          Text(
            l.shoppingSiteCardFindTitle,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(l.shoppingSiteCardFindNote, style: tt.bodyMedium),
          const SizedBox(height: DonySpacing.sm),
          Text(
            merchant == null
                ? l.shoppingSiteReminderGeneric
                : l.shoppingSiteReminder(merchant),
            style: tt.bodyMedium,
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(l.shoppingSiteHelpMerchantCart, style: tt.bodyMedium),
          const SizedBox(height: DonySpacing.lg),
          Text(
            l.shoppingCardRefusedTitle,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            l.shoppingCardRefusedIntro,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.md),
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
          if (withBrowser) ...[
            const SizedBox(height: DonySpacing.base),
            Text(
              l.shoppingSiteBrowserNote,
              key: const Key('shopping-card-refused-browser-note'),
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
