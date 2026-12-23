import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show formatDeclarationLongDay;
import 'package:dony/features/shopping/domain/shopping_delivery_window.dart'
    show kShoppingUnknownDaysMax;
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_other_site_field.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Ce que l'accueil Shopping sait d'un lien avant de l'ouvrir : la boutique,
/// et si elle livre à temps chez le voyageur choisi.
@immutable
class ShoppingLinkVerdict {
  const ShoppingLinkVerdict({
    required this.merchantCode,
    required this.merchantName,
    required this.traveler,
    this.orderBefore,
    this.late = false,
    this.departure,
    this.other,
  });

  /// Code de la vitrine, nul pour un site qu'on ne connaît pas.
  final String? merchantCode;

  /// Nom de la boutique, ou hôte du site.
  final String merchantName;

  /// Prénom du voyageur choisi, ou « le voyageur ».
  final String traveler;

  /// Dernier jour pour commander avec lui, nul s'il n'est pas connu.
  final DateTime? orderBefore;

  /// La boutique livrerait après son départ. Faux et sans [orderBefore] : le
  /// back n'en dit rien, l'app n'affirme rien non plus.
  final bool late;

  /// Son départ, quand il en a plusieurs : c'est lui qui ne convient pas, pas
  /// le voyageur. Nul sinon.
  final DateTime? departure;

  /// Départ assez tardif, quand celui qui est choisi ne convient pas. Sa date
  /// (`departure`) si c'est le même voyageur, nulle si c'est un autre.
  final ({
    String tripId,
    String name,
    DateTime orderBefore,
    DateTime? departure,
  })?
  other;
}

/// Lien accepté : l'adresse, et le voyageur à choisir avant de l'ouvrir s'il
/// change.
typedef ShoppingLinkChoice = ({Uri url, String? tripId});

/// « Collez le lien de l'article » : dit si la boutique livre à temps AVANT
/// d'ouvrir son site, et propose un voyageur qui part plus tard. Rend `null`
/// si la feuille est fermée.
abstract final class ShoppingLinkSheet {
  static const analyticsName = 'shopping/item-link';

  /// [judge] : ce qu'on sait d'une adresse, nul sans voyageur choisi.
  static Future<ShoppingLinkChoice?> show(
    BuildContext context, {
    required ShoppingLinkVerdict? Function(Uri url) judge,
  }) async {
    final l = context.l10n;
    VoidCallback? submit;
    // Disposés par le State du champ, jamais en `whenComplete` : la feuille
    // reste affichée pendant son animation de sortie.
    final canSubmit = ValueNotifier<bool>(false);
    final url = ValueNotifier<Uri?>(null);
    ShoppingLinkVerdict? verdict() => switch (url.value) {
      final Uri u => judge(u),
      null => null,
    };
    final opened = await DonyBottomSheet.show<Uri>(
      context,
      title: l.shoppingLinkSheetTitle,
      analyticsName: analyticsName,
      // Un lien collé peut porter un jeton de session.
      maskReplay: true,
      stickyBottom: ListenableBuilder(
        listenable: Listenable.merge([canSubmit, url]),
        builder: (context, _) {
          final found = verdict();
          final late = found?.late ?? false;
          final other = late ? found?.other : null;
          return DonyButton(
            key: const Key('shopping-link-open'),
            label: other != null
                ? switch (other.departure) {
                    final DateTime day => l.shoppingLinkOpenFor(
                      shoppingEstimatedDayLabel(l, day),
                    ),
                    null => l.shoppingLinkOpenWith(other.name),
                  }
                : late
                ? l.shoppingLinkOpenAnyway
                : l.shoppingLinkOpen,
            onPressed: canSubmit.value ? () => submit?.call() : null,
          );
        },
      ),
      child: ShoppingOtherSiteField(
        canSubmit: canSubmit,
        onSubmitReady: (fn) => submit = fn,
        validUrl: url,
        label: l.shoppingLinkSheetField,
        below: ValueListenableBuilder<Uri?>(
          valueListenable: url,
          builder: (context, _, _) => switch (verdict()) {
            final ShoppingLinkVerdict v => Padding(
              padding: const EdgeInsets.only(top: DonySpacing.base),
              child: _VerdictPanel(verdict: v),
            ),
            null => const SizedBox.shrink(),
          },
        ),
      ),
    );
    if (opened == null) return null;
    // Aussi pour la touche « Aller » du clavier, qui ne passe pas par le
    // bouton.
    final found = judge(opened);
    return (
      url: opened,
      tripId: (found?.late ?? false) ? found?.other?.tripId : null,
    );
  }
}

class _VerdictPanel extends StatelessWidget {
  const _VerdictPanel({required this.verdict});

  final ShoppingLinkVerdict verdict;

  String _lateTitle(AppLocalizations l, {required bool known}) {
    final shop = known ? verdict.merchantName : l.shoppingThisSite;
    final departure = verdict.departure;
    return departure == null
        ? l.shoppingShopLateFor(shop, verdict.traveler)
        : l.shoppingShopLateForDate(
            shop,
            shoppingEstimatedDayLabel(l, departure),
          );
  }

  String _otherMessage(
    AppLocalizations l,
    ({String tripId, String name, DateTime orderBefore, DateTime? departure})
    other,
  ) {
    final before = formatDeclarationLongDay(l.localeName, other.orderBefore);
    final departure = other.departure;
    return departure == null
        ? l.shoppingLinkOtherTraveler(other.name, before)
        : l.shoppingLinkOtherDate(
            other.name,
            shoppingEstimatedDayLabel(l, departure),
            before,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final known = verdict.merchantCode != null;
    final day = verdict.orderBefore;
    final other = verdict.other;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ShoppingMerchantLogo(code: verdict.merchantCode, size: 44),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      verdict.merchantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (day != null)
                      Text(
                        l.shoppingLinkInTime(
                          verdict.traveler,
                          shoppingEstimatedDayLabel(l, day),
                        ),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (day != null) ...[
                const SizedBox(width: DonySpacing.sm),
                DonyIcon('circle-check', size: 22, color: cs.success),
              ],
            ],
          ),
          if (!known) ...[
            const SizedBox(height: DonySpacing.md),
            Text(
              l.shoppingLinkUnknownShop(kShoppingUnknownDaysMax),
              key: const Key('shopping-link-unknown'),
              style: tt.bodyMedium,
            ),
          ],
          if (verdict.late) ...[
            const SizedBox(height: DonySpacing.md),
            DonyStatusBanner(
              key: const Key('shopping-link-late'),
              type: DonyStatusBannerType.warning,
              iconAsset: 'clock',
              title: _lateTitle(l, known: known),
              message: other == null
                  ? l.shoppingLinkNobody
                  : _otherMessage(l, other),
            ),
          ],
        ],
      ),
    );
  }
}
