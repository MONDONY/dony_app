import 'dart:async';
import 'dart:io';

import 'package:dony/core/config/shopping_flag.dart';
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
/// - rappel de paiement du site marchand déjà vu ([bannerMemory], clé Hive
///   `shopping_payment_reminder_seen` comprise ; nul si la mémoire n'est pas
///   enregistrée) : le compte suivant le revoit à sa première visite ;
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
/// Lancé par [loadShoppingConfigAtLaunch] avant d'allumer le drapeau
/// Shopping : tant qu'il est éteint, la barre « Ajouter à ma sélection »
/// n'existe pas, aucun article de la session courante ne peut donc perdre
/// son image. Par sûreté, rien si la sélection compte déjà un article.
Future<void> deleteShoppingFilesOfPreviousRun({
  Future<Directory> Function()? tempRoot,
}) async {
  if (ShoppingSelectionStore.items.isNotEmpty) return;
  await deleteShoppingSelectionFiles(tempRoot: tempRoot);
}

/// Attente au plus du nettoyage de lancement avant d'allumer le drapeau.
const kShoppingLaunchCleanupTimeout = Duration(seconds: 2);

/// Premier chargement du drapeau Shopping (`main.dart`) : lance le
/// nettoyage des images d'une session précédente
/// ([deleteShoppingFilesOfPreviousRun]), lit le drapeau par [load] en même
/// temps, puis attend la fin du nettoyage (au plus [cleanupTimeout], jamais
/// bloquant) AVANT d'allumer le drapeau ([setShoppingConfig]) : aucun
/// article de la session ne peut avoir été ajouté pendant le vidage.
/// Lecture en échec : le drapeau reste éteint ([ShoppingConfig.off]). Ne
/// lève jamais.
Future<void> loadShoppingConfigAtLaunch(
  Future<ShoppingConfig> Function() load, {
  Duration cleanupTimeout = kShoppingLaunchCleanupTimeout,
  Future<Directory> Function()? tempRoot,
}) async {
  final cleanup = deleteShoppingFilesOfPreviousRun(tempRoot: tempRoot);
  final ShoppingConfig config;
  try {
    config = await load();
  } catch (_) {
    // Repli sur ShoppingConfig.off() conservé : le nettoyage finit seul.
    unawaited(cleanup);
    return;
  }
  try {
    await cleanup.timeout(cleanupTimeout);
  } catch (_) {
    // Nettoyage trop lent : le drapeau s'allume quand même, la sélection
    // est encore vide à cet instant.
  }
  setShoppingConfig(config);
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
