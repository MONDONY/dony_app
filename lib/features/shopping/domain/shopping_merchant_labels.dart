import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:dony/l10n/l10n.dart';

/// Libellé AFFICHÉ d'une catégorie de boutique (`fashion`, `electronics`,
/// `beauty`, `home`, `sport`, `other`). Un code inconnu (catégorie ajoutée
/// côté back, inconnue de cette version de l'app) est affiché tel quel, dans
/// les deux langues : la vitrine ne casse jamais.
String shoppingCategoryLabel(AppLocalizations l, String code) {
  switch (code) {
    case 'fashion':
      return l.shoppingCategoryFashion;
    case 'electronics':
      return l.shoppingCategoryElectronics;
    case 'beauty':
      return l.shoppingCategoryBeauty;
    case 'home':
      return l.shoppingCategoryHome;
    case 'sport':
      return l.shoppingCategorySport;
    case 'other':
      return l.shoppingCategoryOther;
    default:
      return code; // i18n-ignore
  }
}

/// Message AFFICHÉ pour un lien refusé : il dit quoi corriger selon la raison
/// du refus ([checkShoppingSiteUrl]).
String shoppingSiteUrlIssueMessage(
  AppLocalizations l,
  ShoppingSiteUrlIssue issue,
) => switch (issue) {
  ShoppingSiteUrlIssue.notHttps => l.shoppingLinkNotHttps,
  ShoppingSiteUrlIssue.tooLong => l.shoppingLinkTooLong,
  ShoppingSiteUrlIssue.hasCredentials => l.shoppingLinkHasCredentials,
  ShoppingSiteUrlIssue.hasFragment => l.shoppingLinkHasFragment,
  ShoppingSiteUrlIssue.hasSpaces => l.shoppingLinkHasSpaces,
  ShoppingSiteUrlIssue.notAWebsite => l.shoppingLinkNotWebsite,
};
