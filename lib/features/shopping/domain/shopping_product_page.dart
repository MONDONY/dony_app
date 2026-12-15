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
  'user',
  'users',
  'logon',
  'identity',
  'your-account',
  'youraccount',
  // Amazon range ses pages de compte sous `/gp/css/` (`order-history`,
  // `homepage.html`) : aucune fiche produit n'y vit.
  'css',
  // Mot de passe, réinitialisation, vérification, espace client : jamais une
  // fiche produit, et le lien qu'on y lit porte souvent un jeton.
  'password',
  'reset',
  'reset-password',
  'forgot',
  'forgot-password',
  'mot-de-passe',
  'motdepasse',
  'verify',
  'verification',
  'activate',
  'activation',
  'confirm',
  'confirmation',
  '2fa',
  'otp',
  'mfa',
  'security',
  'securite',
  'customer',
  'customers',
  'client',
  'espace-client',
  'confirm-email',
  'confirm-account',
  'activate-account',
  'email-confirmation',
};

/// Débuts de segment refusés, quelle que soit la suite (`checkoutv2`,
/// `SignIn`, `login-form`, `account-settings`, `password-change`…).
const _refusedSegmentPrefixes = [
  'account',
  'checkout',
  'signin',
  'login',
  'payment',
  'paiement',
  // Seulement en préfixe : `verify-email`, `reset-password-token`,
  // `password-change`, `forgot_password`. Pas de préfixe plus large
  // (`confirm`, `client`, `security`…) : `confirmed-dress` ou `clientele-bag`
  // sont des noms de produit.
  'password',
  'reset',
  'verify',
  'forgot',
  'mot-de-passe',
  'motdepasse',
  'confirm-',
  'activate-',
  'activation-',
  'verification-',
  'reset-',
];

/// `order` ouvre une page de commandes seulement s'il est seul ou suivi de
/// `-`, `_`, `.` ou `s` (`order`, `order-history`, `order_detail`,
/// `order.html`, `orders`, `orderstatus`) : `ordinateur-portable`,
/// `orderly-dress`, `reorder` restent lisibles.
const _orderPrefix = 'order';
const _orderBoundaries = {'-', '_', '.', 's'};

bool _isOrderSegment(String segment) {
  if (!segment.startsWith(_orderPrefix)) return false;
  if (segment.length == _orderPrefix.length) return true;
  return _orderBoundaries.contains(segment[_orderPrefix.length]);
}

/// Le lecteur de fiche produit peut-il lire [page] ?
///
/// Faux si la page n'est pas en `https` avec un hôte et sans identifiant,
/// si l'hôte commence par un préfixe sensible (`secure.`, `checkout.`,
/// `pay.`, `payment.`, `login.`, `account.`, `accounts.`, `auth.`), ou si un
/// segment du chemin (en minuscules) est un mot refusé (comparé entier :
/// `tote-bag` n'est pas `bag`), commence par `account`, `checkout`,
/// `signin`, `login`, `payment`, `paiement`, `password`, `reset`, `verify`,
/// `forgot`, `mot-de-passe`, `motdepasse`, `confirm-`, `activate-`,
/// `activation-` ou `verification-`, ou est un segment de
/// commandes (`order` seul ou suivi de `-`, `_`, `.` ou `s`). Un segment
/// suivi d'une extension (`cart.html`) est comparé aussi sans elle.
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
    if (_isOrderSegment(segment)) return false;
  }
  return true;
}
