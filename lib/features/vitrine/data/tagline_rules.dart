/// Règles de la phrase d'accroche, les mêmes que le serveur (qui reste
/// l'arbitre, refus 422 `vitrine-tagline-contact`) : 40 caractères, ni numéro
/// de téléphone ni lien. Vérifiées dans l'app pour le dire avant l'envoi.
abstract final class TaglineRules {
  static const maxLength = 40;

  // 6 chiffres ou plus, espaces, points, tirets, barres et parenthèses ignorés.
  static final _phone = RegExp(r'(\d[\s.\-/()]*){6,}');
  static final _link = RegExp(
    r'(https?:|www\.|@|[a-z0-9-]+\.(com|fr|net|org|sn|ci|ml|cm|io|app|info|biz|be|ca|us|co)\b)',
    caseSensitive: false,
  );

  static TaglineIssue check(String value) {
    final text = value.trim();
    // Points de code, comme le serveur (un drapeau en vaut deux).
    if (text.runes.length > maxLength) return TaglineIssue.tooLong;
    if (_phone.hasMatch(text) || _link.hasMatch(text)) {
      return TaglineIssue.contact;
    }
    return TaglineIssue.none;
  }
}

enum TaglineIssue { none, tooLong, contact }
