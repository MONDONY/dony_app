import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:intl/intl.dart';

const _vowels =
    'AEIOUÀÂÄÉÈÊËÎÏÔÖÙÛÜ'; // i18n-ignore : voyelles pour l'élision, pas un texte affiché

/// « 28 nov. 16:40 » / « Nov 28 16:40 », en heure locale.
String formatDeclarationMoment(String localeName, DateTime utc) =>
    DateFormat.MMMd(localeName).add_Hm().format(utc.toLocal());

/// « 28 nov. » / « Nov 28 », en heure locale. Un jour calendaire (`DateTime`
/// local, ex. `arrivalDate`) n'est pas décalé.
String formatDeclarationDay(String localeName, DateTime date) =>
    DateFormat.MMMd(localeName).format(date.toLocal());

/// « 3 décembre » / « December 3 » : jour calendaire en toutes lettres, pour
/// une date en fin de phrase (l'abréviation « déc. » doublerait le point).
String formatDeclarationLongDay(String localeName, DateTime date) =>
    DateFormat.MMMMd(localeName).format(date.toLocal());

/// Vrai quand le français élide « de » devant [name] (« le colis d'Awa »).
bool elidesFrenchDe(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && _vowels.contains(trimmed[0].toUpperCase());
}

/// Heures entières avant la validation automatique, jamais négatives.
int autoConfirmHoursLeft(DateTime autoConfirmAt, DateTime now) {
  final hours = autoConfirmAt.difference(now).inHours;
  return hours < 0 ? 0 : hours;
}

/// Prénom affiché dans un titre : premier mot de [name] (« Moussa D. » →
/// « Moussa »), `''` sans nom.
String firstNameOf(String? name) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) return '';
  return trimmed.split(RegExp(r'\s+')).first;
}

/// Séparateur du résumé « contenu · poids » écrit par le back.
const _summarySeparator = ' · '; // i18n-ignore : séparateur, pas un texte

final _summaryWeight = RegExp(r'^(\d+(?:\.\d+)?) kg$');

/// Résumé d'un colis (`parcelSummary` de `GET /me/pending-confirmations`)
/// dans la langue de l'app.
///
/// Le back l'écrit à partir des catégories STOCKÉES, en français
/// (« Vêtements & tissus, Chaussures · 5 kg »), quelle que soit la langue de
/// l'utilisateur. Chaque catégorie connue est traduite comme sur la fiche du
/// colis ([contentCategoriesDisplayName]) et le poids suit la langue
/// ([formatWeightKg]) ; une catégorie libre reste telle quelle. Un format
/// inattendu est rendu tel quel, jamais vidé.
String localizedParcelSummary(AppLocalizations l, String summary) {
  final trimmed = summary.trim();
  if (trimmed.isEmpty) return '';
  final cut = trimmed.lastIndexOf(_summarySeparator);
  if (cut < 0) {
    return _localizedWeight(l, trimmed) ??
        contentCategoriesDisplayName(l, trimmed);
  }
  final weight = _localizedWeight(
    l,
    trimmed.substring(cut + _summarySeparator.length),
  );
  if (weight == null) return trimmed;
  final content = contentCategoriesDisplayName(l, trimmed.substring(0, cut));
  return content.isEmpty ? weight : '$content$_summarySeparator$weight';
}

String? _localizedWeight(AppLocalizations l, String text) {
  final match = _summaryWeight.firstMatch(text.trim());
  final kg = match == null ? null : double.tryParse(match.group(1)!);
  return kg == null ? null : formatWeightKg(l, kg);
}
