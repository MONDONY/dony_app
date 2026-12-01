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
