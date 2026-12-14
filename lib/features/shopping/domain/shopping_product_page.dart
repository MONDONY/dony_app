/// Pages où le lecteur de fiche produit (`ShoppingProductReader`) a le
/// droit de lancer son script : tout sauf un panier, une caisse, un
/// paiement, une connexion ou un compte (décision D1 du propriétaire).
///
/// Le contrôle porte sur l'adresse seule, AVANT le script : sur une page
/// refusée, rien n'est lancé dans la page. Le script, lui, refuse encore une
/// page qui porte un champ de mot de passe ou de carte, ou un cadre de
/// paiement (`blocked`).
library;

/// Débuts d'hôte refusés (`secure.asos.com`, `checkout.shopify.com`…).
const _refusedHostPrefixes = [
  'secure.',
  'checkout.',
  'pay.',
  'payment.',
  'login.',
  'account.',
  'accounts.',
  'auth.',
];

/// Segments de chemin refusés, comparés entiers et en minuscules : un
/// segment `tote-bag` n'est pas `bag`.
const _refusedSegments = {
  'cart',
  'panier',
  'basket',
  'bag',
  'warenkorb',
  'checkout',
  'caisse',
  'payment',
  'paiement',
  'pay',
  'buy',
  'order',
  'orders',
  'commande',
  'commandes',
  'login',
  'signin',
  'sign-in',
  'connexion',
  'register',
  'inscription',
  'account',
  'accounts',
  'compte',
  'myaccount',
  'my-account',
  'mon-compte',
  'profile',
  'profil',
  'wallet',
  'ap',
  'auth',
};

/// Débuts de segment refusés (`checkoutv2`, `SignIn`, `login-form`…).
const _refusedSegmentPrefixes = [
  'checkout',
  'signin',
  'login',
  'payment',
  'paiement',
];

/// Le lecteur de fiche produit peut-il lire [page] ?
///
/// Faux si la page n'est pas en `https` avec un hôte et sans identifiant,
/// si l'hôte commence par un préfixe sensible (`secure.`, `checkout.`,
/// `pay.`, `payment.`, `login.`, `account.`, `accounts.`, `auth.`), ou si un
/// segment du chemin (en minuscules) est un mot refusé ou commence par
/// `checkout`, `signin`, `login`, `payment` ou `paiement`. Un segment suivi
/// d'une extension (`cart.html`) est comparé aussi sans elle.
bool isShoppingProductPageReadable(Uri page) {
  if (page.scheme.toLowerCase() != 'https' ||
      page.host.isEmpty ||
      page.userInfo.isNotEmpty) {
    return false;
  }
  final host = page.host.toLowerCase();
  for (final prefix in _refusedHostPrefixes) {
    if (host.startsWith(prefix)) return false;
  }
  for (final raw in page.pathSegments) {
    final segment = raw.toLowerCase();
    if (segment.isEmpty) continue;
    final dot = segment.indexOf('.');
    final stem = dot > 0 ? segment.substring(0, dot) : segment;
    if (_refusedSegments.contains(segment) || _refusedSegments.contains(stem)) {
      return false;
    }
    for (final prefix in _refusedSegmentPrefixes) {
      if (segment.startsWith(prefix)) return false;
    }
  }
  return true;
}
