/// Lien d'un site marchand saisi ou collé par l'utilisateur (« Autre site »,
/// champ de recherche de la vitrine Shopping).
library;

/// Longueur maximale d'un lien accepté, `https://` ajouté compris.
const int kShoppingSiteUrlMaxLength = 500;

/// Espaces, caractères de contrôle et barre oblique inverse : jamais dans un
/// lien accepté (un `\` peut faire lire un autre hôte que celui affiché).
final RegExp _forbiddenChars = RegExp(r'[\s\x00-\x1F\x7F\\]');

/// Début d'un schéma (`https:`, `javascript:`, `intent:`…).
final RegExp _schemePrefix = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:');

/// `hôte:port` saisi sans schéma (`shop.example.com:8443/panier`) : le `:`
/// est suivi d'un port, pas d'un schéma.
final RegExp _hostWithPort = RegExp(r'^[^/?#:@]+:\d+(?:[/?#]|$)');

/// Nom d'hôte : lettres, chiffres, tirets et points, en minuscules (Uri les
/// abaisse).
final RegExp _hostChars = RegExp(r'^[a-z0-9.-]+$');

final RegExp _hasLetter = RegExp('[a-z]');

/// Lien `https` à ouvrir dans le site marchand, ou `null` s'il est refusé.
///
/// Un lien saisi sans schéma reçoit `https://` (`zara.com/fr` donne
/// `https://zara.com/fr`). Sont refusés : tout autre schéma (`http:`,
/// `javascript:`, `data:`, `intent:`, `mailto:`…), un hôte vide, sans point
/// (`localhost`) ou en adresse IP, un espace ou un caractère de contrôle, des
/// identifiants (`user:pass@`), un fragment (`#…`) et plus de
/// [kShoppingSiteUrlMaxLength] caractères. Un port explicite, un chemin et des
/// paramètres sont acceptés.
Uri? parseShoppingSiteUrl(String input) {
  final text = input.trim();
  if (text.isEmpty || _forbiddenChars.hasMatch(text)) return null;

  final String candidate;
  if (text.startsWith('//')) {
    candidate = 'https:$text';
  } else if (text.contains('://') ||
      (_schemePrefix.hasMatch(text) && !_hostWithPort.hasMatch(text))) {
    // Schéma explicite : seul `https` passe (contrôlé après l'analyse).
    candidate = text;
  } else {
    candidate = 'https://$text';
  }
  if (candidate.length > kShoppingSiteUrlMaxLength) return null;

  final Uri uri;
  try {
    uri = Uri.parse(candidate);
  } on FormatException {
    return null;
  }
  if (uri.scheme != 'https') return null;
  if (uri.userInfo.isNotEmpty || uri.hasFragment) return null;
  if (uri.port < 1 || uri.port > 65535) return null;
  if (!_isPublicHostName(uri.host)) return null;
  return uri;
}

/// Nom de domaine public : au moins deux étiquettes non vides, et une
/// dernière étiquette qui porte une lettre (écarte `localhost`, `a`, les
/// adresses IPv4 même abrégées et les adresses IPv6).
bool _isPublicHostName(String host) {
  if (host.isEmpty || !_hostChars.hasMatch(host)) return false;
  final labels = host.split('.');
  if (labels.length < 2 || labels.any((l) => l.isEmpty)) return false;
  return _hasLetter.hasMatch(labels.last);
}
