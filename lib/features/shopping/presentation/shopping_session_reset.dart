import 'dart:async';
import 'dart:io';

import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Oublie ce que la partie Shopping garde pour le compte qui part :
/// déconnexion, changement de compte, nouvelle inscription ou suppression
/// (`AccountResetGuard`, appelé par `app.dart`).
///
/// - accords de réception retenus pour la session
///   ([resetShoppingConsentMemory]) ;
/// - achat gardé par « Trouver un voyageur » ([ShoppingCartDraftStore]) ;
/// - articles de la sélection Yadony ([ShoppingSelectionStore]) et leurs
///   images, dans le dossier temporaire `shopping_selection` : vidé sans
///   attente, ses échecs tus ([deleteShoppingSelectionFiles]) ;
/// - repli du rappel de paiement du site marchand ([bannerMemory], nul si la
///   mémoire n'est pas enregistrée) ;
/// - cookies des sites marchands : la WebView les garde dans le magasin
///   partagé du téléphone, et un deuxième compte ouvrirait Amazon ou Shein
///   déjà connecté comme le premier. Le vidage ne bloque rien et ses échecs
///   sont tus ([clearShoppingSiteCookies]). Le même magasin sert à la page
///   de vérification d'identité, liée au compte : la vider est sans effet.
void resetShoppingSessionMemory({ShoppingSiteBannerMemory? bannerMemory}) {
  resetShoppingConsentMemory();
  ShoppingCartDraftStore.clear();
  ShoppingSelectionStore.clear();
  unawaited(deleteShoppingSelectionFiles());
  bannerMemory?.reset();
  unawaited(clearShoppingSiteCookies());
}

/// Lancement de l'app : vide le dossier des images de la sélection
/// ([deleteShoppingSelectionFiles]). La sélection ne vit qu'en mémoire : une
/// session arrêtée sans déconnexion (app tuée, téléphone redémarré) y laisse
/// des images que plus rien ne référence. Ne lève jamais.
///
/// Appelé par `main.dart` au premier chargement du drapeau Shopping, avant
/// de l'allumer : tant qu'il est éteint, la barre « Ajouter à ma
/// sélection » n'existe pas, aucun article de la session courante ne peut
/// donc perdre son image. Par sûreté, rien si la sélection compte déjà un
/// article.
Future<void> deleteShoppingFilesOfPreviousRun({
  Future<Directory> Function()? tempRoot,
}) async {
  if (ShoppingSelectionStore.items.isNotEmpty) return;
  await deleteShoppingSelectionFiles(tempRoot: tempRoot);
}

/// Vide les cookies de la WebView (`WebViewCookieManager`). Ne lève jamais :
/// une plateforme sans gestionnaire de cookies (tests, ordinateur) ou un
/// refus du système ne doit pas faire échouer la déconnexion.
Future<void> clearShoppingSiteCookies() async {
  try {
    await WebViewCookieManager().clearCookies();
  } catch (_) {
    // Rien à vider ici : la session Yadony se ferme quand même.
  }
}
