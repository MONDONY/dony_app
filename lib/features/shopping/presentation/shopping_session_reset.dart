import 'dart:async';
import 'dart:io';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Oublie ce que la partie Shopping garde pour le compte qui part :
/// déconnexion, changement de compte, nouvelle inscription ou suppression
/// (`AccountResetGuard`, appelé par `app.dart`).
///
/// - accords de réception retenus pour la session
///   ([resetShoppingConsentMemory]) ;
/// - articles de la sélection Yadony ([ShoppingSelectionStore]) et leurs
///   images, dans le dossier `shopping_selection` de l'app : vidé sans
///   attente, ses échecs tus ([deleteShoppingSelectionFiles]) ; la liste
///   gardée sur le téléphone part avec ([selectionVault]) ;
/// - articles déjà mis dans le panier, cochés pendant une commande
///   ([cartChecks]) ;
/// - voyageur choisi ([ShoppingTripChoiceStore], gardé dans le même coffre
///   que la liste) et ville de livraison ([destinationMemory]) ;
/// - poids, destinataire et moyen de paiement réglés sur « Réserver », et
///   ceux de la dernière demande partie ([ShoppingReservationMemory]) ;
/// - étapes d'achat déjà mesurées ([ShoppingReachedLog]) ;
/// - rappel de paiement du site marchand déjà vu ([bannerMemory], clé Hive
///   `shopping_payment_reminder_seen` comprise ; nul si la mémoire n'est pas
///   enregistrée) : le compte suivant le revoit à sa première visite ;
/// - cookies des sites marchands : la WebView les garde dans le magasin
///   partagé du téléphone, et un deuxième compte ouvrirait Amazon ou Shein
///   déjà connecté comme le premier. Le vidage ne bloque rien et ses échecs
///   sont tus ([clearShoppingSiteCookies]). Le même magasin sert à la page
///   de vérification d'identité, liée au compte : la vider est sans effet.
void resetShoppingSessionMemory({
  ShoppingSiteBannerMemory? bannerMemory,
  ShoppingSelectionVault? selectionVault,
  ShoppingDestinationMemory? destinationMemory,
  ShoppingCartChecksVault? cartChecks,
}) {
  resetShoppingConsentMemory();
  unawaited(selectionVault?.forget());
  unawaited(cartChecks?.forget());
  ShoppingSelectionStore.clear();
  ShoppingTripChoiceStore.clear();
  ShoppingReservationMemory.clear();
  ShoppingReachedLog.clear();
  destinationMemory?.reset();
  unawaited(deleteShoppingSelectionFiles());
  bannerMemory?.reset();
  unawaited(clearShoppingSiteCookies());
}

/// Lancement de l'app : remet la liste gardée sur le téléphone
/// ([ShoppingSelectionVault.restore]), l'écrit ensuite à chaque changement,
/// puis efface les images qu'aucun article n'utilise
/// ([deleteUnusedShoppingImages]) : une session arrêtée sans déconnexion
/// (app tuée, téléphone redémarré) en laisse. Ne lève jamais.
///
/// Lancé par [loadShoppingConfigAtLaunch] avant d'allumer le drapeau
/// Shopping : tant qu'il est éteint, la barre « Ajouter » n'existe pas,
/// aucun article de la session courante ne peut donc perdre son image.
/// Trousseau illisible : la liste gardée existe peut-être encore, aucune
/// image n'est effacée.
Future<void> restoreShoppingSelectionAtLaunch({
  ShoppingSelectionVault? vault,
  Future<Directory> Function()? root,
}) async {
  final readable = await vault?.restore() ?? true;
  vault?.start();
  if (!readable) return;
  await deleteUnusedShoppingImages({
    for (final item in ShoppingSelectionStore.items)
      ?item.localImagePath?.split('/').last,
  }, root: root);
}

/// Attente au plus du nettoyage de lancement avant d'allumer le drapeau.
const kShoppingLaunchCleanupTimeout = Duration(seconds: 2);

/// Premier chargement du drapeau Shopping (`main.dart`) : remet la liste
/// gardée et nettoie ses images
/// ([restoreShoppingSelectionAtLaunch]), lit le drapeau par [load] en même
/// temps, puis attend la fin du nettoyage (au plus [cleanupTimeout], jamais
/// bloquant) AVANT d'allumer le drapeau ([setShoppingConfig]) : aucun
/// article de la session ne peut avoir été ajouté pendant le vidage.
/// Lecture en échec : le drapeau reste éteint ([ShoppingConfig.off]). Ne
/// lève jamais.
Future<void> loadShoppingConfigAtLaunch(
  Future<ShoppingConfig> Function() load, {
  Duration cleanupTimeout = kShoppingLaunchCleanupTimeout,
  ShoppingSelectionVault? vault,
  Future<Directory> Function()? root,
}) async {
  final cleanup = restoreShoppingSelectionAtLaunch(vault: vault, root: root);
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
    // Trop lent : le drapeau s'allume quand même. Un article ajouté avant la
    // fin n'est jamais écrasé (`ShoppingSelectionVault.restore`).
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
