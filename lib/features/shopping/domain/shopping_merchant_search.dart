import 'package:dony/features/shopping/data/models/shopping_merchant.dart';

/// Ordre d'affichage des catégories de boutique connues de l'app. Une
/// catégorie ajoutée côté back, inconnue de cette version, vient après.
const List<String> kShoppingCategoryOrder = [
  'fashion',
  'electronics',
  'beauty',
  'home',
  'sport',
  'other',
];

/// Catégories portées par au moins une boutique de [merchants] : les connues
/// dans l'ordre de [kShoppingCategoryOrder], puis les autres dans l'ordre où
/// elles apparaissent. Sert aux puces de filtre de la vitrine.
List<String> shoppingCategoriesOf(List<ShoppingMerchant> merchants) {
  final present = <String>{for (final m in merchants) ...m.categories};
  return [
    for (final c in kShoppingCategoryOrder)
      if (present.contains(c)) c,
    for (final c in present)
      if (!kShoppingCategoryOrder.contains(c)) c,
  ];
}

/// Boutiques de [merchants] qui portent [category] (toutes si `null`) et dont
/// le nom contient [query], sans tenir compte de la casse, des accents, des
/// espaces ni des signes (« h&m », « hm » et « H M » trouvent H&M). Une
/// recherche vide, ou faite seulement de signes, garde toutes les boutiques.
/// L'ordre de la vitrine est conservé.
List<ShoppingMerchant> filterShoppingMerchants(
  List<ShoppingMerchant> merchants, {
  String query = '',
  String? category,
}) {
  final needle = _searchKey(query);
  return [
    for (final m in merchants)
      if ((category == null || m.categories.contains(category)) &&
          (needle.isEmpty || _searchKey(m.name).contains(needle)))
        m,
  ];
}

/// Le texte saisi dans la recherche ressemble à un lien plutôt qu'à un nom
/// de boutique :
/// - sans espace : un point, une barre ou un deux-points ;
/// - avec des espaces (texte de partage collé, « Regarde ça https://… ») :
///   `http://` ou `https://`, ou un mot qui a la forme d'un nom de site
///   (`zara.com/fr`, `www.asos.com`, extension de 2 à 6 lettres). Le lien
///   est alors refusé pour ses espaces (recette du 17/12, LIEN-03) au lieu
///   d'une recherche de boutique vaine ; « h m », « Mr. Price » ou
///   « E.Leclerc drive » restent des noms.
///
/// Décide si la vitrine propose « Ouvrir ce site » (lien valide) ou explique
/// le refus (lien invalide) ; la validation elle-même reste à
/// `checkShoppingSiteUrl`.
bool looksLikeShoppingLink(String input) {
  final text = input.trim();
  if (text.isEmpty) return false;
  if (!_space.hasMatch(text)) {
    return text.contains('.') || text.contains('/') || text.contains(':');
  }
  return _webScheme.hasMatch(text) ||
      text.split(_spaces).any(_siteNameWord.hasMatch);
}

final RegExp _space = RegExp(r'\s');
final RegExp _spaces = RegExp(r'\s+');

/// `http://` ou `https://`, où qu'il soit dans le texte.
final RegExp _webScheme = RegExp('https?://', caseSensitive: false);

/// Mot qui a la forme d'un nom de site : étiquettes séparées par des points,
/// extension de 2 à 6 lettres, port, chemin ou paramètres facultatifs. Une
/// initiale (« H.M », « Mr. ») ou une extension longue (« E.Leclerc ») n'en
/// est pas un.
final RegExp _siteNameWord = RegExp(
  r'^(?:[a-z0-9-]+\.)+[a-z]{2,6}(?::\d+)?(?:[/?#]\S*)?$',
  caseSensitive: false,
);

/// Boutique de [merchants] dont le site est celui de [url] : même hôte, au
/// préfixe `www.` / `www2.` près. Un lien collé vers une boutique connue
/// garde ainsi son code (mesures, demande pré-remplie). `null` sinon : un
/// hôte qui ne fait que commencer comme une boutique ne compte pas.
ShoppingMerchant? shoppingMerchantForUrl(
  List<ShoppingMerchant> merchants,
  Uri url,
) {
  final host = _bareHost(url.host);
  if (host.isEmpty) return null;
  for (final m in merchants) {
    if (_bareHost(m.startUrl.host) == host) return m;
  }
  return null;
}

String _bareHost(String host) =>
    host.toLowerCase().replaceFirst(RegExp(r'^www\d*\.'), '');

/// Lettres accentuées et leur lettre de base, rang pour rang.
const String _accented = 'àâäáãçéèêëîïíôöóõùûüúÿñ'; // i18n-ignore
const String _plain = 'aaaaaceeeeiiioooouuuuyn';

final RegExp _notAlphanumeric = RegExp('[^a-z0-9]');

/// Clé de comparaison : minuscules, sans accents, lettres et chiffres seuls.
String _searchKey(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final index = _accented.indexOf(char);
    buffer.write(index < 0 ? char : _plain[index]);
  }
  return buffer
      .toString()
      .replaceAll('\u0153', 'oe')
      .replaceAll('\u00e6', 'ae')
      .replaceAll(_notAlphanumeric, '');
}
