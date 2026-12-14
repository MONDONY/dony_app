/// Lien d'un site marchand saisi ou collé par l'utilisateur (« Autre site »,
/// champ de recherche de la vitrine Shopping).
library;

import 'package:flutter/foundation.dart';

/// Longueur maximale d'un lien accepté, `https://` ajouté compris, mesurée
/// aussi après normalisation (un caractère non ASCII s'écrit `%XX`).
const int kShoppingSiteUrlMaxLength = 500;

/// Pourquoi un lien est refusé : chaque raison a son message, qui dit quoi
/// corriger.
enum ShoppingSiteUrlIssue {
  /// Autre schéma que `https` (`http:`, `javascript:`, `intent:`…).
  notHttps,

  /// Plus de [kShoppingSiteUrlMaxLength] caractères.
  tooLong,

  /// Identifiants dans l'adresse (`user:pass@`, ou tout `@` avant l'hôte).
  hasCredentials,

  /// Fragment (`#…`) en fin de lien.
  hasFragment,

  /// Espaces : souvent un texte de partage collé avec le lien.
  hasSpaces,

  /// Pas un nom de site public (hôte vide, sans point, adresse IP, caractère
  /// interdit, port invalide…).
  notAWebsite,
}

/// Résultat de [checkShoppingSiteUrl] : l'adresse acceptée, ou la raison du
/// refus.
@immutable
class ShoppingSiteUrlCheck {
  const ShoppingSiteUrlCheck.valid(Uri this.url) : issue = null;

  const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue this.issue)
    : url = null;

  /// Adresse `https` à ouvrir, `null` si le lien est refusé.
  final Uri? url;

  /// Raison du refus, `null` si le lien est accepté.
  final ShoppingSiteUrlIssue? issue;
}

/// Espaces (y compris tabulations et retours à la ligne).
final RegExp _spaces = RegExp(r'\s');

/// Caractères de contrôle et barre oblique inverse (un `\` peut faire lire un
/// autre hôte que celui affiché).
final RegExp _forbiddenChars = RegExp(r'[\x00-\x1F\x7F\\]');

/// Schéma en tête du texte seulement (`https:`, `javascript:`…) : un `://`
/// dans les paramètres (`?redirect=https://…`) n'en est pas un.
final RegExp _leadingScheme = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*):');

/// `hôte:port` saisi sans schéma (`shop.example.com:8443/panier`) : le `:`
/// est suivi d'un port, pas d'un schéma.
final RegExp _hostWithPort = RegExp(r'^[^/?#:@]+:\d+(?:[/?#]|$)');

/// Fin de l'autorité (hôte et port) : début du chemin, des paramètres ou du
/// fragment.
final RegExp _authorityEnd = RegExp('[/?#]');

/// Schémas connus qui ne sont pas des identifiants : `mailto:a@b` reste un
/// lien « pas https », alors que `user:pass@zara.com` est un identifiant.
const Set<String> _knownSchemes = {
  'http',
  'https',
  'javascript',
  'data',
  'intent',
  'mailto',
  'tel',
  'sms',
  'market',
  'file',
  'ftp',
  'about',
  'blob',
  'content',
};

/// Le texte, lu comme `hôte/chemin`, porte un `@` avant le chemin.
bool _authorityHasAt(String text) {
  final end = text.indexOf(_authorityEnd);
  return (end < 0 ? text : text.substring(0, end)).contains('@');
}

/// Nom d'hôte : lettres, chiffres, tirets et points, en minuscules (Uri les
/// abaisse). Un hôte accentué (IDN en Unicode) est refusé ; sa forme
/// `xn--…` passe.
final RegExp _hostChars = RegExp(r'^[a-z0-9.-]+$');

final RegExp _hasLetter = RegExp('[a-z]');

/// Vérifie un lien saisi ou collé et dit pourquoi il est refusé.
///
/// Un lien saisi sans schéma reçoit `https://` (`zara.com/fr` donne
/// `https://zara.com/fr`). Refusés : espaces ([ShoppingSiteUrlIssue.hasSpaces]),
/// tout autre schéma que `https` ([ShoppingSiteUrlIssue.notHttps]), un `@`
/// avant l'hôte ([ShoppingSiteUrlIssue.hasCredentials]), un hôte vide, sans
/// point, en adresse IP ou accentué, un caractère de contrôle, un port hors
/// de 1 à 65535 ([ShoppingSiteUrlIssue.notAWebsite]), un fragment
/// ([ShoppingSiteUrlIssue.hasFragment]) et plus de
/// [kShoppingSiteUrlMaxLength] caractères avant ou après normalisation
/// ([ShoppingSiteUrlIssue.tooLong]). Un port explicite, un chemin et des
/// paramètres sont acceptés.
ShoppingSiteUrlCheck checkShoppingSiteUrl(String input) {
  const refusedSite = ShoppingSiteUrlCheck.refused(
    ShoppingSiteUrlIssue.notAWebsite,
  );
  final text = input.trim();
  if (text.isEmpty) return refusedSite;
  if (_spaces.hasMatch(text)) {
    return const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue.hasSpaces);
  }
  if (_forbiddenChars.hasMatch(text)) return refusedSite;

  final String candidate;
  final scheme = _leadingScheme.firstMatch(text);
  if (text.startsWith('//')) {
    candidate = 'https:$text';
  } else if (scheme != null && !_hostWithPort.hasMatch(text)) {
    final name = scheme.group(1)!.toLowerCase();
    // `user:pass@zara.com` saisi sans schéma : `user:` n'est pas un schéma.
    if (!_knownSchemes.contains(name) &&
        !text.substring(scheme.end).startsWith('//') &&
        _authorityHasAt(text)) {
      return const ShoppingSiteUrlCheck.refused(
        ShoppingSiteUrlIssue.hasCredentials,
      );
    }
    if (name != 'https') {
      return const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue.notHttps);
    }
    // `https:evil.com` : aucun hôte annoncé par `//`.
    if (!text.substring(scheme.end).startsWith('//')) return refusedSite;
    candidate = text;
  } else {
    candidate = 'https://$text';
  }

  // Tout `@` avant l'hôte, lu dans le texte brut (`https://@hôte` aussi).
  final rest = candidate.substring(candidate.indexOf('//') + 2);
  final end = rest.indexOf(_authorityEnd);
  final authority = end < 0 ? rest : rest.substring(0, end);
  if (authority.contains('@')) {
    return const ShoppingSiteUrlCheck.refused(
      ShoppingSiteUrlIssue.hasCredentials,
    );
  }

  final Uri uri;
  try {
    uri = Uri.parse(candidate);
  } on FormatException {
    return refusedSite;
  }
  if (uri.scheme != 'https') {
    return const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue.notHttps);
  }
  if (uri.userInfo.isNotEmpty) {
    return const ShoppingSiteUrlCheck.refused(
      ShoppingSiteUrlIssue.hasCredentials,
    );
  }
  if (uri.port < 1 || uri.port > 65535) return refusedSite;
  if (!_isPublicHostName(uri.host)) return refusedSite;
  if (uri.hasFragment) {
    return const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue.hasFragment);
  }
  if (candidate.length > kShoppingSiteUrlMaxLength ||
      uri.toString().length > kShoppingSiteUrlMaxLength) {
    return const ShoppingSiteUrlCheck.refused(ShoppingSiteUrlIssue.tooLong);
  }
  return ShoppingSiteUrlCheck.valid(uri);
}

/// Lien `https` à ouvrir dans le site marchand, ou `null` s'il est refusé
/// (raison : [checkShoppingSiteUrl]).
Uri? parseShoppingSiteUrl(String input) => checkShoppingSiteUrl(input).url;

/// Nom de domaine public : au moins deux étiquettes non vides, et une
/// dernière étiquette qui porte une lettre (écarte `localhost`, `a`, les
/// adresses IPv4 même abrégées et les adresses IPv6).
bool _isPublicHostName(String host) {
  if (host.isEmpty || !_hostChars.hasMatch(host)) return false;
  final labels = host.split('.');
  if (labels.length < 2 || labels.any((l) => l.isEmpty)) return false;
  return _hasLetter.hasMatch(labels.last);
}
